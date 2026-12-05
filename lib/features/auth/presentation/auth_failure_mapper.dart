import 'package:trello_clone/features/auth/domain/auth_failure.dart';

/// Russian text for [failure], taken from the auth spec table.
///
/// Widgets call this function and do not keep their own copies of the
/// sentences. Exception messages are never parsed.
String mapAuthFailureToMessage(AuthFailure failure) {
  return switch (failure) {
    InvalidEmail() => 'Введите корректный email',
    InvalidPassword() => 'Пароль должен быть от 8 до 128 символов',
    PasswordMismatch() => 'Пароли не совпадают',
    EmailAlreadyInUse() => 'Этот email уже зарегистрирован',
    InvalidCredentials() => 'Неверный email или пароль',
    RegistrationSessionFailure() =>
      'Аккаунт создан, но сессия не сохранена. Войдите с теми же данными.',
    StorageFailure() => 'Не удалось изменить сохранённую сессию',
    StorageReadFailure() => 'Не удалось восстановить сессию',
    DatabaseFailure() => 'Не удалось выполнить операцию с данными',
  };
}
