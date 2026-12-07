import 'package:desks/core/domain/failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_failure.freezed.dart';

/// Why an auth operation failed.
///
/// The nine variants match the table in
/// `openspec/specs/auth/spec.md` (Тексты форм и состояние отправки).
@freezed
sealed class AuthFailure with _$AuthFailure implements Failure {
  const new _();

  const factory invalidEmail() = InvalidEmail;

  const factory invalidPassword() = InvalidPassword;

  const factory passwordMismatch() = PasswordMismatch;

  const factory emailAlreadyInUse() = EmailAlreadyInUse;

  const factory invalidCredentials() = InvalidCredentials;

  const factory registrationSessionFailure() = RegistrationSessionFailure;

  const factory storageFailure() = StorageFailure;

  const factory storageReadFailure() = StorageReadFailure;

  const factory databaseFailure() = DatabaseFailure;
}
