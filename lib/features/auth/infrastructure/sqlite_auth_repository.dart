import 'package:desks/core/database/app_database.dart' as db;
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/infrastructure/password_hasher.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/infrastructure/users_dao.dart';
import 'package:fpdart/fpdart.dart';
import 'package:sqlite3/sqlite3.dart'
    show SqlError, SqlExtendedError, SqliteException;

/// SQLite users plus the `current_user_id` session key.
///
/// SQLite and secure storage are not one transaction. A failed session write
/// after a successful insert leaves the user row in place.
final class SqliteAuthRepository implements IAuthRepository {
  /// [clock] supplies the UTC instant stored as `created_at` milliseconds.
  /// Tests pass a fixed clock. The default is [DateTime.now], then converted
  /// to UTC.
  new({
    required this._usersDao,
    required this._passwordHasher,
    required this._sessionStorage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final UsersDao _usersDao;
  final PasswordHasher _passwordHasher;
  final ISessionStorage _sessionStorage;
  final DateTime Function() _clock;

  @override
  Future<Either<AuthFailure, User>> register({
    required EmailAddress email,
    required Password password,
  }) async {
    final normalizedEmail = email.getOrCrash();
    final plainPassword = password.getOrCrash();

    final db.User? existing;
    try {
      existing = await _usersDao.findByEmail(normalizedEmail);
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }
    if (existing != null) {
      return const Left(AuthFailure.emailAlreadyInUse());
    }

    final String passwordHash;
    try {
      passwordHash = await _passwordHasher.hashPassword(plainPassword);
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }
    final id = UniqueId();
    final createdAt = _nowUtc();
    try {
      await _usersDao.insertUser(
        db.UsersCompanion.insert(
          id: id.getOrCrash(),
          email: normalizedEmail,
          passwordHash: passwordHash,
          createdAt: createdAt.millisecondsSinceEpoch,
        ),
      );
    } on SqliteException catch (exception) {
      if (_isUniqueViolation(exception)) {
        return const Left(AuthFailure.emailAlreadyInUse());
      }
      return const Left(AuthFailure.databaseFailure());
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }

    try {
      await _sessionStorage.writeCurrentUserId(id.getOrCrash());
    } on Object {
      return const Left(AuthFailure.registrationSessionFailure());
    }

    return Right(
      User(
        id: id,
        email: EmailAddress.fromTrustedString(normalizedEmail),
        createdAt: createdAt,
      ),
    );
  }

  @override
  Future<Either<AuthFailure, User>> login({
    required EmailAddress email,
    required Password password,
  }) async {
    final normalizedEmail = email.getOrCrash();
    final plainPassword = password.getOrCrash();

    final db.User? row;
    try {
      row = await _usersDao.findByEmail(normalizedEmail);
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }
    if (row == null) {
      return const Left(AuthFailure.invalidCredentials());
    }

    final bool matches;
    try {
      matches = await _passwordHasher.verify(
        password: plainPassword,
        storedHash: row.passwordHash,
      );
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }
    if (!matches) {
      return const Left(AuthFailure.invalidCredentials());
    }

    try {
      await _sessionStorage.writeCurrentUserId(row.id);
    } on Object {
      return const Left(AuthFailure.storageFailure());
    }

    return Right(_userFromRow(row));
  }

  @override
  Future<Either<AuthFailure, Option<User>>> getCurrentUser() async {
    final String? userId;
    try {
      userId = await _sessionStorage.readCurrentUserId();
    } on Object {
      return const Left(AuthFailure.storageReadFailure());
    }
    if (userId == null) {
      return const Right(None());
    }

    final db.User? row;
    try {
      row = await _usersDao.findById(userId);
    } on Object {
      return const Left(AuthFailure.databaseFailure());
    }
    if (row != null) {
      return Right(Some(_userFromRow(row)));
    }

    try {
      await _sessionStorage.deleteCurrentUserId();
    } on Object {
      return const Left(AuthFailure.storageFailure());
    }
    return const Right(None());
  }

  @override
  Future<Either<AuthFailure, Unit>> logout() async {
    try {
      await _sessionStorage.deleteCurrentUserId();
    } on Object {
      return const Left(AuthFailure.storageFailure());
    }
    return const Right(unit);
  }

  DateTime _nowUtc() {
    return DateTime.fromMillisecondsSinceEpoch(
      _clock().toUtc().millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  User _userFromRow(db.User row) {
    return User(
      id: UniqueId.fromTrustedString(row.id),
      email: EmailAddress.fromTrustedString(row.email),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
    );
  }
}

bool _isUniqueViolation(SqliteException exception) {
  if (exception.extendedResultCode ==
      SqlExtendedError.SQLITE_CONSTRAINT_UNIQUE) {
    return true;
  }
  return exception.resultCode == SqlError.SQLITE_CONSTRAINT &&
      exception.message.toUpperCase().contains('UNIQUE');
}
