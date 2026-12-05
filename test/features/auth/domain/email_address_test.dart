import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';

void main() {
  group('openspec/specs/auth/spec.md — '
      'Requirement: Нормализация и проверка email', () {
    test('Scenario: Пробелы и регистр', () {
      const input = '  User@Example.com  ';
      final email = EmailAddress(input);

      expect(email.isValid(), isTrue);
      expect(email.getOrCrash(), 'user@example.com');
      expect(
        email.value,
        const Right<ValueFailure, String>('user@example.com'),
      );
      expect(email, EmailAddress('user@example.com'));
    });

    test('Scenario: Некорректный email — user@example', () {
      const input = 'user@example';
      final email = EmailAddress(input);

      expect(email.isValid(), isFalse);
      expect(
        email.value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidFormat(failedValue: input),
        ),
      );
    });

    test('Scenario: Некорректный email — пробел внутри', () {
      const input = 'user @example.com';
      final email = EmailAddress(input);

      expect(email.isValid(), isFalse);
      expect(
        email.value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidFormat(failedValue: input),
        ),
      );
    });

    test('Scenario: Некорректный email — без @', () {
      const input = 'userexample.com';
      final email = EmailAddress(input);

      expect(email.isValid(), isFalse);
      expect(
        email.value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidFormat(failedValue: input),
        ),
      );
    });

    test('Scenario: Некорректный email — длина 254 валидна, '
        '255 после trim невалидна', () {
      final validCore = _emailOfLength(254);
      final validInput = '  ${validCore.toUpperCase()}  ';
      final valid = EmailAddress(validInput);

      expect(validInput.length, greaterThan(254));
      expect(valid.isValid(), isTrue);
      expect(valid.getOrCrash(), validCore);
      expect(valid.getOrCrash().length, 254);

      final invalidCore = _emailOfLength(255);
      final invalidInput = '  $invalidCore  ';
      final invalid = EmailAddress(invalidInput);

      expect(invalidCore.length, 255);
      expect(invalid.isValid(), isFalse);
      expect(
        invalid.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(
            failedValue: invalidInput,
            maxLength: 254,
          ),
        ),
      );
    });

    test('Requirement: Нормализация и проверка email — '
        'пустая и пробельная строка', () {
      expect(EmailAddress('').isValid(), isFalse);
      expect(
        EmailAddress('').value,
        const Left<ValueFailure, String>(ValueFailure.empty(failedValue: '')),
      );
      expect(EmailAddress('   ').isValid(), isFalse);
      expect(
        EmailAddress('   ').value,
        const Left<ValueFailure, String>(
          ValueFailure.empty(failedValue: '   '),
        ),
      );
    });

    test('Requirement: Нормализация и проверка email — fromTrustedString', () {
      const normalized = 'user@example.com';
      final trusted = EmailAddress.fromTrustedString(normalized);

      expect(trusted.isValid(), isTrue);
      expect(trusted.getOrCrash(), normalized);
      expect(trusted.value, const Right<ValueFailure, String>(normalized));
      expect(trusted, EmailAddress(normalized));

      const stored = '  Not-Revalidated  ';
      final raw = EmailAddress.fromTrustedString(stored);

      expect(raw.isValid(), isTrue);
      expect(raw.getOrCrash(), stored);
    });
  });
}

/// `a@b.` plus a `c` tail, so the result matches the email pattern.
String _emailOfLength(int length) {
  const prefix = 'a@b.';
  return prefix + ('c' * (length - prefix.length));
}
