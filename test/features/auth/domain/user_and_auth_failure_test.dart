import 'package:flutter_test/flutter_test.dart';
import 'package:trello_clone/core/domain/failure.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/user.dart';

void main() {
  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    test('Scenario: Успешная регистрация — равенство User', () {
      const id = UniqueId.fromTrustedString(
        '550e8400-e29b-41d4-a716-446655440000',
      );
      final email = EmailAddress.fromTrustedString('user@example.com');
      final createdAt = DateTime.utc(2026, 12, 5, 9);

      final user = User(id: id, email: email, createdAt: createdAt);
      final same = User(id: id, email: email, createdAt: createdAt);
      final otherId = User(
        id: const UniqueId.fromTrustedString(
          '123e4567-e89b-42d3-a456-426614174000',
        ),
        email: email,
        createdAt: createdAt,
      );
      final otherEmail = User(
        id: id,
        email: EmailAddress.fromTrustedString('other@example.com'),
        createdAt: createdAt,
      );
      final otherTime = User(
        id: id,
        email: email,
        createdAt: createdAt.add(const Duration(milliseconds: 1)),
      );

      expect(createdAt.isUtc, isTrue);
      expect(user, same);
      expect(user.hashCode, same.hashCode);
      expect(user.id, id);
      expect(user.email, email);
      expect(user.createdAt, createdAt);
      expect(user, isNot(equals(otherId)));
      expect(user, isNot(equals(otherEmail)));
      expect(user, isNot(equals(otherTime)));
    });
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Тексты форм и состояние отправки', () {
    test('Scenario: Отображение ошибок — 9 вариантов AuthFailure', () {
      const failures = <AuthFailure>[
        AuthFailure.invalidEmail(),
        AuthFailure.invalidPassword(),
        AuthFailure.passwordMismatch(),
        AuthFailure.emailAlreadyInUse(),
        AuthFailure.invalidCredentials(),
        AuthFailure.registrationSessionFailure(),
        AuthFailure.storageFailure(),
        AuthFailure.storageReadFailure(),
        AuthFailure.databaseFailure(),
      ];

      expect(failures, hasLength(9));
      for (final failure in failures) {
        expect(failure, isA<Failure>());
      }

      for (var i = 0; i < failures.length; i++) {
        for (var j = i + 1; j < failures.length; j++) {
          expect(failures[i], isNot(equals(failures[j])));
        }
      }

      expect(
        const AuthFailure.invalidEmail(),
        const AuthFailure.invalidEmail(),
      );
      expect(
        const AuthFailure.registrationSessionFailure(),
        const AuthFailure.registrationSessionFailure(),
      );
    });
  });
}
