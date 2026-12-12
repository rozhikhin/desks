import 'dart:async';
import 'dart:isolate';

import 'package:desks/core/database/app_database.dart' as db;
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/infrastructure/password_hasher.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/infrastructure/sqlite_auth_repository.dart';
import 'package:desks/features/auth/infrastructure/users_dao.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

const _password = 'Secret123!';
const _email = 'user@example.com';
final _registeredAt = DateTime.utc(2026, 12, 5, 9, 30, 1);
const _userId = '550e8400-e29b-41d4-a716-446655440000';

void main() {
  late db.AppDatabase database;
  late _MemorySessionStorage session;
  late SqliteAuthRepository repository;

  setUp(() {
    database = db.AppDatabase(NativeDatabase.memory());
    session = _MemorySessionStorage();
    repository = _repositoryFor(database.usersDao, session);
  });

  tearDown(() async {
    await database.close();
  });

  group('openspec/specs/auth/spec.md — Requirement: Хеш пароля', () {
    test('Scenario: Успешная запись хеша', () async {
      final result = await repository.register(
        email: EmailAddress(_email),
        password: Password(_password),
      );
      final user = _requireUser(result);
      final row = await _singleUser(database);
      final stored = row.read<String>('password_hash');
      final parts = stored.split(r'$');
      final persisted =
          '${row.read<String>('id')}|'
          '${row.read<String>('email')}|'
          '$stored|'
          '${session.currentUserId}';

      expect(stored.startsWith(r'pbkdf2_sha256$100000$'), isTrue);
      expect(parts, hasLength(4));
      expect(persisted.contains(_password), isFalse);
      expect(user.email.getOrCrash(), _email);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    test('Scenario: Успешная регистрация', () async {
      final result = await repository.register(
        email: EmailAddress('  User@Example.com  '),
        password: Password(_password),
      );
      final user = _requireUser(result);
      final row = await _singleUser(database);

      expect(await _userCount(database), 1);
      expect(row.read<String>('email'), _email);
      expect(row.read<String>('id'), user.id.getOrCrash());
      expect(row.read<int>('created_at'), _registeredAt.millisecondsSinceEpoch);
      expect(user.createdAt, _registeredAt);
      expect(user.createdAt.isUtc, isTrue);
      expect(user.email.getOrCrash(), _email);
      expect(session.currentUserId, user.id.getOrCrash());
      _expectUuidV4(user.id.getOrCrash());
    });

    test('Scenario: Пользователь создан, но сессия не сохранена', () async {
      session.writeError = StateError('keyring write failed');

      final result = await repository.register(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.registrationSessionFailure()),
      );
      expect(await _userCount(database), 1);
      expect(session.currentUserId, isNull);
      final row = await _singleUser(database);
      expect(row.read<String>('email'), _email);
    });

    test('Scenario: Дубликат email', () async {
      final first = _requireUser(
        await repository.register(
          email: EmailAddress(_email),
          password: Password(_password),
        ),
      );

      final second = await repository.register(
        email: EmailAddress(_email),
        password: Password('Another123!'),
      );

      expect(
        second,
        const Left<AuthFailure, User>(AuthFailure.emailAlreadyInUse()),
      );
      expect(await _userCount(database), 1);
      expect(session.currentUserId, first.id.getOrCrash());
    });

    test('ошибка базы -> databaseFailure, сессия не пишется', () async {
      session.currentUserId = 'keep';
      await database.customStatement('DROP TABLE users');

      final result = await repository.register(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      expect(session.currentUserId, 'keep');
    });
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Нормализация и проверка email', () {
    test('Scenario: Пробелы и регистр — COLLATE NOCASE, '
        'вторая строка не создаётся', () async {
      await _insertUser(database, id: _userId, email: 'User@Example.com');
      final found = await database.usersDao.findByEmail(_email);

      expect(found, isNotNull);
      expect(found!.email, 'User@Example.com');

      final result = await repository.register(
        email: EmailAddress('  User@Example.com  '),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.emailAlreadyInUse()),
      );
      expect(await _userCount(database), 1);
      expect(session.currentUserId, isNull);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    test('Scenario: Дубликат email — UNIQUE при гонке', () async {
      await _insertUser(database, id: _userId, email: _email);
      final dao = _BlindEmailUsersDao(database);
      repository = _repositoryFor(dao, session);

      final result = await repository.register(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(dao.insertCalled, isTrue);
      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.emailAlreadyInUse()),
      );
      expect(await _userCount(database), 1);
      expect(session.currentUserId, isNull);
      final row = await _singleUser(database);
      expect(row.read<String>('password_hash'), 'hash');
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Вход', () {
    test('Scenario: Успешный вход', () async {
      final registered = _requireUser(
        await repository.register(
          email: EmailAddress(_email),
          password: Password(_password),
        ),
      );
      session.currentUserId = 'stale-session';

      final result = await repository.login(
        email: EmailAddress('  User@Example.com  '),
        password: Password(_password),
      );
      final user = _requireUser(result);

      expect(user.id, registered.id);
      expect(user.email.getOrCrash(), _email);
      expect(user.createdAt, _registeredAt);
      expect(session.currentUserId, registered.id.getOrCrash());
      expect(await _userCount(database), 1);
    });

    test('Scenario: Неверные учётные данные — неизвестный email', () async {
      session.currentUserId = 'keep';

      final result = await repository.login(
        email: EmailAddress('missing@example.com'),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidCredentials()),
      );
      expect(session.currentUserId, 'keep');
      expect(await _userCount(database), 0);
    });

    test('неизвестный email запускает dummy PBKDF2-проверку '
        'для выравнивания времени ответа', () async {
      var isolateRuns = 0;
      final spyHasher = PasswordHasher(
        isolateRunner: <R>(computation) async {
          isolateRuns++;
          return await computation();
        },
      );
      final spyRepo = SqliteAuthRepository(
        usersDao: database.usersDao,
        passwordHasher: spyHasher,
        sessionStorage: session,
        clock: () => _registeredAt,
      );

      final result = await spyRepo.login(
        email: EmailAddress('missing@example.com'),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidCredentials()),
      );
      expect(isolateRuns, 1);
    });

    test('Scenario: Неверные учётные данные — неверный пароль', () async {
      final registered = _requireUser(
        await repository.register(
          email: EmailAddress(_email),
          password: Password(_password),
        ),
      );

      final result = await repository.login(
        email: EmailAddress(_email),
        password: Password('Wrong123!'),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidCredentials()),
      );
      expect(session.currentUserId, registered.id.getOrCrash());
    });

    test('Scenario: Неверные учётные данные — битый password_hash', () async {
      await _insertUser(
        database,
        id: _userId,
        email: _email,
        passwordHash: 'not-a-hash',
      );
      session.currentUserId = 'keep';

      final result = await repository.login(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidCredentials()),
      );
      expect(session.currentUserId, 'keep');
    });

    test('Scenario: Сессию не удалось сохранить', () async {
      final registered = _requireUser(
        await repository.register(
          email: EmailAddress(_email),
          password: Password(_password),
        ),
      );
      session
        ..currentUserId = 'stale-session'
        ..writeError = StateError('keyring write failed');

      final result = await repository.login(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.storageFailure()),
      );
      expect(session.currentUserId, 'stale-session');
      expect(await _userCount(database), 1);
      final row = await _singleUser(database);
      expect(row.read<String>('id'), registered.id.getOrCrash());
    });

    test('ошибка базы -> databaseFailure, сессия не меняется', () async {
      session.currentUserId = 'keep';
      await database.customStatement('DROP TABLE users');

      final result = await repository.login(
        email: EmailAddress(_email),
        password: Password(_password),
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      expect(session.currentUserId, 'keep');
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Старт и автологин', () {
    test('Scenario: Сессия жива', () async {
      const createdAtMs = 1764923401000;
      await _insertUser(
        database,
        id: _userId,
        email: _email,
        createdAt: createdAtMs,
      );
      session.currentUserId = _userId;

      final result = await repository.getCurrentUser();
      final option = _requireOption(result);
      final user = option.toNullable();

      expect(option.isSome(), isTrue);
      expect(user, isNotNull);
      expect(user!.id.getOrCrash(), _userId);
      expect(user.email.getOrCrash(), _email);
      expect(user.createdAt.isUtc, isTrue);
      expect(user.createdAt.millisecondsSinceEpoch, createdAtMs);
      expect(session.currentUserId, _userId);
    });

    test('Scenario: Ключа нет', () async {
      final result = await repository.getCurrentUser();

      expect(result, const Right<AuthFailure, Option<User>>(None()));
      expect(session.currentUserId, isNull);
    });

    test('Scenario: Secure storage недоступно', () async {
      session
        ..currentUserId = _userId
        ..readError = StateError('keyring read failed');

      final result = await repository.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.storageReadFailure()),
      );
      expect(session.currentUserId, _userId);
      expect(session.deleteCalls, 0);
    });

    test('Scenario: Пользователь уже удалён из базы', () async {
      session.currentUserId = 'missing-user';

      final result = await repository.getCurrentUser();

      expect(result, const Right<AuthFailure, Option<User>>(None()));
      expect(session.currentUserId, isNull);
      expect(session.deleteCalls, 1);
    });

    test('Scenario: Ошибка базы при проверке сессии', () async {
      session.currentUserId = _userId;
      await database.customStatement('DROP TABLE users');

      final result = await repository.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.databaseFailure()),
      );
      expect(session.currentUserId, _userId);
      expect(session.deleteCalls, 0);
    });

    test('Scenario: Сбой удаления осиротевшего ключа', () async {
      session
        ..currentUserId = 'missing-user'
        ..deleteError = StateError('keyring delete failed');

      final result = await repository.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.storageFailure()),
      );
      expect(session.currentUserId, 'missing-user');
      expect(session.deleteCalls, 1);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Выход', () {
    test('Scenario: Нажата кнопка «Выйти»', () async {
      await _insertUser(database, id: _userId, email: _email);
      session.currentUserId = _userId;

      final result = await repository.logout();

      expect(result, const Right<AuthFailure, Unit>(unit));
      expect(session.currentUserId, isNull);
      expect(await _userCount(database), 1);

      final again = await repository.getCurrentUser();
      expect(again, const Right<AuthFailure, Option<User>>(None()));
    });

    test('Scenario: Сессию не удалось удалить', () async {
      await _insertUser(database, id: _userId, email: _email);
      session
        ..currentUserId = _userId
        ..deleteError = StateError('keyring delete failed');

      final result = await repository.logout();

      expect(
        result,
        const Left<AuthFailure, Unit>(AuthFailure.storageFailure()),
      );
      expect(session.currentUserId, _userId);
      expect(await _userCount(database), 1);

      final current = _requireOption(await repository.getCurrentUser());
      expect(current.toNullable()?.id.getOrCrash(), _userId);
    });

    test('IsolateSpawnException in PasswordHasher maps to databaseFailure '
        'without mutating DB or Keyring', () async {
      Future<R> failingRunner<R>(FutureOr<R> Function() computation) {
        return Future<R>.error(IsolateSpawnException('isolate spawn failed'));
      }

      final failingHasher = PasswordHasher(isolateRunner: failingRunner);
      final repoWithFailingHasher = SqliteAuthRepository(
        usersDao: database.usersDao,
        passwordHasher: failingHasher,
        sessionStorage: session,
        clock: () => _registeredAt,
      );

      final registerResult = await repoWithFailingHasher.register(
        email: EmailAddress(_email),
        password: Password(_password),
      );
      expect(
        registerResult,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      expect(await _userCount(database), 0);
      expect(session.currentUserId, isNull);

      // Existing user row still present; login verification isolate error
      // returns databaseFailure without writing session.
      final validHash = await const PasswordHasher().hashPassword(_password);
      await _insertUser(
        database,
        id: _userId,
        email: _email,
        passwordHash: validHash,
      );

      final loginResult = await repoWithFailingHasher.login(
        email: EmailAddress(_email),
        password: Password(_password),
      );
      expect(
        loginResult,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      expect(session.currentUserId, isNull);
    });
  });
}

SqliteAuthRepository _repositoryFor(
  UsersDao usersDao,
  _MemorySessionStorage session,
) {
  return SqliteAuthRepository(
    usersDao: usersDao,
    passwordHasher: const PasswordHasher(),
    sessionStorage: session,
    clock: () => _registeredAt,
  );
}

Future<void> _insertUser(
  db.AppDatabase database, {
  required String id,
  required String email,
  String passwordHash = 'hash',
  int createdAt = 1,
}) {
  return database.customStatement(
    'INSERT INTO users (id, email, password_hash, created_at) '
    'VALUES (?, ?, ?, ?)',
    <Object>[id, email, passwordHash, createdAt],
  );
}

Future<int> _userCount(db.AppDatabase database) async {
  final row = await database
      .customSelect('SELECT COUNT(*) AS c FROM users')
      .getSingle();
  return row.read<int>('c');
}

Future<QueryRow> _singleUser(db.AppDatabase database) {
  return database
      .customSelect('SELECT id, email, password_hash, created_at FROM users')
      .getSingle();
}

User _requireUser(Either<AuthFailure, User> result) {
  return result.match(
    (failure) => fail('expected Right, got $failure'),
    (user) => user,
  );
}

Option<User> _requireOption(Either<AuthFailure, Option<User>> result) {
  return result.match(
    (failure) => fail('expected Right, got $failure'),
    (option) => option,
  );
}

void _expectUuidV4(String value) {
  expect(value.length, 36);
  expect(Uuid.isValidUUID(fromString: value), isTrue);
  expect(value[14], '4');
  expect('89ab'.contains(value[19]), isTrue);
}

final class _MemorySessionStorage implements ISessionStorage {
  String? currentUserId;
  StateError? readError;
  StateError? writeError;
  StateError? deleteError;
  int deleteCalls = 0;

  @override
  Future<String?> readCurrentUserId() async {
    final error = readError;
    if (error != null) {
      throw error;
    }
    return currentUserId;
  }

  @override
  Future<void> writeCurrentUserId(String userId) async {
    final error = writeError;
    if (error != null) {
      throw error;
    }
    currentUserId = userId;
  }

  @override
  Future<void> deleteCurrentUserId() async {
    deleteCalls++;
    final error = deleteError;
    if (error != null) {
      throw error;
    }
    currentUserId = null;
  }
}

final class _BlindEmailUsersDao extends UsersDao {
  new(super.attachedDatabase);

  bool insertCalled = false;

  @override
  Future<db.User?> findByEmail(String normalizedEmail) async => null;

  @override
  Future<void> insertUser(db.UsersCompanion entry) {
    insertCalled = true;
    return super.insertUser(entry);
  }
}
