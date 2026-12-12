import 'dart:async';

import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// Event published on [AuthService.sessionChanges] when a session mutates.
@immutable
sealed class SessionChange {
  const new();

  /// A user authenticated and the session key was persisted.
  const factory authenticated(User user) = SessionAuthenticated;

  /// The persisted session was removed by sign-out.
  const factory unauthenticated() = SessionUnauthenticated;

  /// Account creation succeeded, but writing `current_user_id` failed.
  const factory registrationPersistenceFailed() =
      SessionRegistrationPersistenceFailed;
}

/// Session became authenticated for [user].
final class SessionAuthenticated extends SessionChange {
  /// Creates an authenticated change carrying [user].
  const new(this.user);

  /// Authenticated account.
  final User user;

  @override
  bool operator ==(Object other) {
    return other is SessionAuthenticated &&
        other.runtimeType == runtimeType &&
        other.user == user;
  }

  @override
  int get hashCode => Object.hash(runtimeType, user);
}

/// Session became unauthenticated after sign-out.
final class SessionUnauthenticated extends SessionChange {
  /// Creates an unauthenticated session change.
  const new();
}

/// Account row was saved, but session persistence failed.
final class SessionRegistrationPersistenceFailed extends SessionChange {
  /// Creates a registration-session persistence failure change.
  const new();
}

/// Registration, sign-in, session restore, and sign-out.
///
/// Owns session persistence serialization and publishes [sessionChanges].
/// The only collaborator is [IAuthRepository].
///
/// Not `final`: presentation tests implement it with mocktail.
class AuthService {
  /// Creates the auth coordinator around [IAuthRepository].
  new(this._repository);

  final IAuthRepository _repository;
  final StreamController<SessionChange> _sessionController =
      StreamController<SessionChange>.broadcast();
  Future<void> _queue = Future<void>.value();
  var _disposed = false;

  /// Broadcast stream of completed session mutations.
  Stream<SessionChange> get sessionChanges => _sessionController.stream;

  /// Checks [email], then [password], then exact [confirmPassword].
  ///
  /// [EmailAddress] is first, [Password] is second, then
  /// `password != confirmPassword` with no `trim`. Any of those three
  /// failures returns without calling [IAuthRepository].
  Future<Either<AuthFailure, User>> register({
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    final emailAddress = EmailAddress(email);
    if (!emailAddress.isValid()) {
      return Future<Either<AuthFailure, User>>.syncValue(
        const Left(AuthFailure.invalidEmail()),
      );
    }

    final validPassword = Password(password);
    if (!validPassword.isValid()) {
      return Future<Either<AuthFailure, User>>.syncValue(
        const Left(AuthFailure.invalidPassword()),
      );
    }

    if (password != confirmPassword) {
      return Future<Either<AuthFailure, User>>.syncValue(
        const Left(AuthFailure.passwordMismatch()),
      );
    }

    return _serialized(() async {
      final result = await _repository.register(
        email: emailAddress,
        password: validPassword,
      );
      switch (result) {
        case Right(:final value):
          _emitSessionChange(SessionChange.authenticated(value));
        case Left(value: RegistrationSessionFailure()):
          _emitSessionChange(
            const SessionChange.registrationPersistenceFailed(),
          );
        case Left():
          break;
      }
      return result;
    });
  }

  /// Checks [EmailAddress] and [Password], then [IAuthRepository.login].
  Future<Either<AuthFailure, User>> login({
    required String email,
    required String password,
  }) {
    final emailAddress = EmailAddress(email);
    if (!emailAddress.isValid()) {
      return Future<Either<AuthFailure, User>>.syncValue(
        const Left(AuthFailure.invalidEmail()),
      );
    }

    final validPassword = Password(password);
    if (!validPassword.isValid()) {
      return Future<Either<AuthFailure, User>>.syncValue(
        const Left(AuthFailure.invalidPassword()),
      );
    }

    return _serialized(() async {
      final result = await _repository.login(
        email: emailAddress,
        password: validPassword,
      );
      if (result case Right(:final value)) {
        _emitSessionChange(SessionChange.authenticated(value));
      }
      return result;
    });
  }

  /// Serialized read of the persisted session via
  /// [IAuthRepository.getCurrentUser].
  Future<Either<AuthFailure, Option<User>>> getCurrentUser() {
    return _serialized(_repository.getCurrentUser);
  }

  /// Serialized sign-out via [IAuthRepository.logout].
  Future<Either<AuthFailure, Unit>> logout() {
    return _serialized(() async {
      final result = await _repository.logout();
      if (result case Right()) {
        _emitSessionChange(const SessionChange.unauthenticated());
      }
      return result;
    });
  }

  /// Closes [sessionChanges] and ignores subsequent late emissions.
  Future<void> dispose() async {
    _disposed = true;
    if (!_sessionController.isClosed) {
      await _sessionController.close();
    }
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } on Object catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  void _emitSessionChange(SessionChange change) {
    if (!_disposed && !_sessionController.isClosed) {
      _sessionController.add(change);
    }
  }
}
