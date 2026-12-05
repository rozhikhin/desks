import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/password.dart';
import 'package:trello_clone/features/auth/domain/user.dart';

/// Auth persistence: register, sign in, restore the session, sign out.
abstract interface class IAuthRepository {
  /// Creates a user and opens a session.
  Future<Either<AuthFailure, User>> register({
    required EmailAddress email,
    required Password password,
  });

  /// Opens a session for an existing user.
  Future<Either<AuthFailure, User>> login({
    required EmailAddress email,
    required Password password,
  });

  /// [None] when no session is stored.
  Future<Either<AuthFailure, Option<User>>> getCurrentUser();

  /// Drops the current session.
  Future<Either<AuthFailure, Unit>> logout();
}
