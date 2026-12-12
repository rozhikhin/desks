import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  group('openspec/specs/auth/spec.md — Requirement: Правила пароля', () {
    test('Scenario: Короткий или слишком длинный пароль — 7 символов', () {
      const input = '1234567';
      final password = Password(input);

      expect(input.length, 7);
      expect(password.isValid(), isFalse);
      expect(
        password.value,
        const Left<ValueFailure, String>(
          ValueFailure.tooShort(failedValue: '***', minLength: 8),
        ),
      );
    });

    test('Scenario: Короткий или слишком длинный пароль — пустая строка', () {
      expect(Password('').isValid(), isFalse);
    });

    test('Scenario: Короткий или слишком длинный пароль — 8 символов', () {
      const input = '12345678';
      final password = Password(input);

      expect(input.length, 8);
      expect(password.isValid(), isTrue);
      expect(password.getOrCrash(), input);
      expect(password.value, const Right<ValueFailure, String>(input));
    });

    test('Scenario: Короткий или слишком длинный пароль — 128 символов', () {
      final input = 'a' * 128;
      final password = Password(input);

      expect(input.length, 128);
      expect(password.isValid(), isTrue);
      expect(password.getOrCrash(), input);
    });

    test('Scenario: Короткий или слишком длинный пароль — 129 символов', () {
      final input = 'a' * 129;
      final password = Password(input);

      expect(input.length, 129);
      expect(password.isValid(), isFalse);
      expect(
        password.value,
        const Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: '***', maxLength: 128),
        ),
      );
    });

    test('Requirement: Правила пароля — пробелы не обрезаются', () {
      const padded = '  123456';
      const spaces = '        ';

      expect(padded.length, 8);
      expect(spaces.length, 8);

      final paddedPassword = Password(padded);
      final spacesPassword = Password(spaces);

      expect(paddedPassword.isValid(), isTrue);
      expect(paddedPassword.getOrCrash(), padded);
      expect(spacesPassword.isValid(), isTrue);
      expect(spacesPassword.getOrCrash(), spaces);
    });

    test(
      'Requirement: Правила пароля — toString не содержит открытый пароль',
      () {
        const secret = 'SuperSecret123';
        final password = Password(secret);

        expect(password.isValid(), isTrue);
        expect(password.getOrCrash(), secret);
        expect(password.toString(), 'Password(***)');
        expect(password.toString(), isNot(contains(secret)));

        const shortSecret = 'secret7';
        expect(shortSecret.length, 7);
        final shortPassword = Password(shortSecret);
        expect(shortPassword.toString(), isNot(contains(shortSecret)));
        final shortFailure = shortPassword.value.getLeft().toNullable();
        expect(shortFailure.toString(), isNot(contains(shortSecret)));

        final longSecret = 'LongSecret_${'x' * 120}';
        final longPassword = Password(longSecret);
        expect(longPassword.toString(), isNot(contains(longSecret)));
        final longFailure = longPassword.value.getLeft().toNullable();
        expect(longFailure.toString(), isNot(contains(longSecret)));
      },
    );
  });
}
