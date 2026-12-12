import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'login_form_cubit.freezed.dart';

/// Fields and the in-flight flag for `/login`.
@freezed
sealed class LoginFormState with _$LoginFormState {
  /// [password] is kept exactly as typed, including surrounding spaces.
  const factory({
    @Default('') String email,
    @Default('') String password,
    @Default(false) bool isSubmitting,
    String? emailError,
    String? passwordError,
    AuthFailure? failure,
    User? user,
  }) = _LoginFormState;

  const new _();

  @override
  String toString() {
    return 'LoginFormState('
        'email: $email, '
        'password: ***, '
        'isSubmitting: $isSubmitting, '
        'emailError: $emailError, '
        'passwordError: $passwordError, '
        'failure: $failure, '
        'user: $user)';
  }
}

/// Empty-field checks, then [AuthService.login].
///
/// Email emptiness is `trim().isEmpty`. Password emptiness is `isEmpty`
/// with no `trim`. A second [submit] while [LoginFormState.isSubmitting]
/// returns without calling the service.
final class LoginFormCubit extends Cubit<LoginFormState> {
  /// [AuthService] performs format checks and persistence.
  new(this._authService) : super(const LoginFormState());

  final AuthService _authService;

  /// Stores [value] and clears the email field error.
  void emailChanged(String value) {
    emit(state.copyWith(email: value, emailError: null));
  }

  /// Stores [value] as typed and clears the password field error.
  void passwordChanged(String value) {
    emit(state.copyWith(password: value, passwordError: null));
  }

  /// Validates emptiness, then calls [AuthService.login].
  Future<void> submit() async {
    if (state.isSubmitting) {
      return;
    }

    final email = state.email;
    final password = state.password;
    final emailError = email.trim().isEmpty ? 'Введите email' : null;
    final passwordError = password.isEmpty ? 'Введите пароль' : null;
    if (emailError != null || passwordError != null) {
      emit(
        state.copyWith(
          emailError: emailError,
          passwordError: passwordError,
          failure: null,
          user: null,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        emailError: null,
        passwordError: null,
        failure: null,
        user: null,
      ),
    );

    final result = await _authService.login(email: email, password: password);
    if (isClosed) {
      return;
    }
    result.match(
      (failure) => emit(state.copyWith(isSubmitting: false, failure: failure)),
      (user) => emit(state.copyWith(isSubmitting: false, user: user)),
    );
  }
}
