import 'package:flutter_test/flutter_test.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/presentation/auth_failure_mapper.dart';

void main() {
  group('openspec/specs/auth/spec.md — '
      'Requirement: Тексты форм и состояние отправки', () {
    test('Scenario: Отображение ошибок — все 9 вариантов AuthFailure', () {
      final expected = <AuthFailure, String>{
        const AuthFailure.invalidEmail(): 'Введите корректный email',
        const AuthFailure.invalidPassword():
            'Пароль должен быть от 8 до 128 символов',
        const AuthFailure.passwordMismatch(): 'Пароли не совпадают',
        const AuthFailure.emailAlreadyInUse(): 'Этот email уже зарегистрирован',
        const AuthFailure.invalidCredentials(): 'Неверный email или пароль',
        const AuthFailure.registrationSessionFailure():
            'Аккаунт создан, но сессия не сохранена. '
            'Войдите с теми же данными.',
        const AuthFailure.storageFailure():
            'Не удалось изменить сохранённую сессию',
        const AuthFailure.storageReadFailure():
            'Не удалось восстановить сессию',
        const AuthFailure.databaseFailure():
            'Не удалось выполнить операцию с данными',
      };

      expect(expected, hasLength(9));
      for (final entry in expected.entries) {
        expect(mapAuthFailureToMessage(entry.key), entry.value);
      }
    });
  });
}
