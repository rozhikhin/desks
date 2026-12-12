import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'register_form_cubit.freezed.dart';

/// Fields and the in-flight flag for `/register`.
@freezed
sealed class RegisterFormState with _$RegisterFormState {
  /// [password] and [confirmPassword] are kept exactly as typed.
  const factory({
    @Default('') String email,
    @Default('') String password,
    @Default('') String confirmPassword,
    @Default(false) bool isSubmitting,
    String? emailError,
    String? passwordError,
    String? confirmPasswordError,
    AuthFailure? failure,
    User? user,
  }) = _RegisterFormState;

  const new _();

  @override
  String toString() {
    return 'RegisterFormState('
        'email: $email, '
        'password: ***, '
        'confirmPassword: ***, '
        'isSubmitting: $isSubmitting, '
        'emailError: $emailError, '
        'passwordError: $passwordError, '
        'confirmPasswordError: $confirmPasswordError, '
        'failure: $failure, '
        'user: $user)';
  }
}

/// Empty-field checks, then [AuthService.register].
///
/// Email emptiness is `trim().isEmpty`. Password and confirmation emptiness
/// are `isEmpty` with no `trim`. A second [submit] while
/// [RegisterFormState.isSubmitting] returns without calling the service.
final class RegisterFormCubit extends Cubit<RegisterFormState> {
  /// [AuthService] performs format checks, the password match, and persistence.
  new(this._authService) : super(const RegisterFormState());

  final AuthService _authService;

  /// Stores [value] and clears the email field error.
  void emailChanged(String value) {
    emit(state.copyWith(email: value, emailError: null));
  }

  /// Stores [value] as typed and clears the password field error.
  void passwordChanged(String value) {
    emit(state.copyWith(password: value, passwordError: null));
  }

  /// Stores [value] as typed and clears the confirmation field error.
  void confirmPasswordChanged(String value) {
    emit(state.copyWith(confirmPassword: value, confirmPasswordError: null));
  }

  /// Validates emptiness, then calls [AuthService.register].
  Future<void> submit() async {
    if (state.isSubmitting) {
      return;
    }

    final email = state.email;
    final password = state.password;
    final confirmPassword = state.confirmPassword;
    final emailError = email.trim().isEmpty ? 'Введите email' : null;
    final passwordError = password.isEmpty ? 'Введите пароль' : null;
    final confirmPasswordError = confirmPassword.isEmpty
        ? 'Повторите пароль'
        : null;
    if (emailError != null ||
        passwordError != null ||
        confirmPasswordError != null) {
      emit(
        state.copyWith(
          emailError: emailError,
          passwordError: passwordError,
          confirmPasswordError: confirmPasswordError,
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
        confirmPasswordError: null,
        failure: null,
        user: null,
      ),
    );

    final result = await _authService.register(
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );
    if (isClosed) {
      return;
    }
    result.match(
      (failure) => emit(state.copyWith(isSubmitting: false, failure: failure)),
      (user) => emit(state.copyWith(isSubmitting: false, user: user)),
    );
  }
}
