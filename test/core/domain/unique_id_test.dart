import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:uuid/uuid.dart';

void main() {
  group(
    'openspec/project.md — Данные и валидация — идентификаторы UUID v4',
    () {
      const raw = '550e8400-e29b-41d4-a716-446655440000';
      const other = '123e4567-e89b-42d3-a456-426614174000';

      test('Scenario: UniqueId() генерирует валидный UUID v4 '
          'и два последовательных вызова дают разные значения', () {
        final first = UniqueId();
        final second = UniqueId();
        final firstValue = first.getOrCrash();
        final secondValue = second.getOrCrash();

        expect(first.isValid(), isTrue);
        expect(second.isValid(), isTrue);
        _expectUuidV4(firstValue);
        _expectUuidV4(secondValue);
        expect(firstValue, isNot(secondValue));
        expect(first, isNot(equals(second)));
      });

      test(
        'Scenario: UniqueId.fromUniqueString принимает валидный UUID v4',
        () {
          final result = UniqueId.fromUniqueString(raw);

          expect(result.isRight(), isTrue);
          final id = result.fold(
            (_) => fail('expected Right'),
            (value) => value,
          );
          expect(id.getOrCrash(), raw);
          expect(id.isValid(), isTrue);
          expect(id, const UniqueId.fromTrustedString(raw));
        },
      );

      test('Scenario: UniqueId.fromUniqueString отклоняет пустую строку '
          'как ValueFailure.invalidUniqueId', () {
        expect(
          UniqueId.fromUniqueString(''),
          const Left<ValueFailure, UniqueId>(
            ValueFailure.invalidUniqueId(failedValue: ''),
          ),
        );
      });

      test('Scenario: UniqueId.fromUniqueString отклоняет некорректную '
          'строку как ValueFailure.invalidUniqueId', () {
        const input = 'not-a-uuid';

        expect(
          UniqueId.fromUniqueString(input),
          const Left<ValueFailure, UniqueId>(
            ValueFailure.invalidUniqueId(failedValue: input),
          ),
        );
      });

      test('Scenario: UniqueId с одинаковым UUID равны по == и hashCode', () {
        final parsed = UniqueId.fromUniqueString(raw)
            .fold((_) => fail('expected Right'), (value) => value);
        const trusted = UniqueId.fromTrustedString(raw);
        const trustedAgain = UniqueId.fromTrustedString(raw);

        expect(parsed, trusted);
        expect(parsed.hashCode, trusted.hashCode);
        expect(trusted, trustedAgain);
        expect(trusted.hashCode, trustedAgain.hashCode);
        expect(trusted, isNot(equals(const UniqueId.fromTrustedString(other))));
      });

      test('Scenario: fromTrustedString сохраняет уже проверенный id '
          'без повторной валидации', () {
        const stored = 'not-a-uuid';
        const trusted = UniqueId.fromTrustedString(stored);

        expect(trusted.isValid(), isTrue);
        expect(trusted.getOrCrash(), stored);
        expect(trusted.value, const Right<ValueFailure, String>(stored));
      });
    },
  );
}

void _expectUuidV4(String value) {
  expect(value.length, 36);
  expect(Uuid.isValidUUID(fromString: value), isTrue);
  expect(value[14], '4');
  expect(value[8], '-');
  expect(value[13], '-');
  expect(value[18], '-');
  expect(value[23], '-');
  expect('89ab'.contains(value[19]), isTrue);
}
