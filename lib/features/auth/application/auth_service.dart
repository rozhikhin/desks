import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/i_auth_repository.dart';
import 'package:trello_clone/features/auth/domain/password.dart';
import 'package:trello_clone/features/auth/domain/user.dart';

/// Registration, sign-in, session restore, and sign-out.
///
/// The only collaborator is [IAuthRepository].
///
/// Not `final`: presentation tests implement it with mocktail.
class AuthService {
  new(this._repository);

  final IAuthRepository _repository;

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

    return _repository.register(email: emailAddress, password: validPassword);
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

    return _repository.login(email: emailAddress, password: validPassword);
  }

  /// Forwards [IAuthRepository.getCurrentUser].
  Future<Either<AuthFailure, Option<User>>> getCurrentUser() {
    return _repository.getCurrentUser();
  }

  /// Forwards [IAuthRepository.logout].
  Future<Either<AuthFailure, Unit>> logout() {
    return _repository.logout();
  }
}
