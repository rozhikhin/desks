import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';

void main() {
  group(
    'openspec/specs/kanban/cards.md — Requirement: Название и описание',
    () {
      test('Scenario: Пустое название — строка из пробелов', () {
        const input = '   ';
        final title = CardTitle(input);

        expect(title.isValid(), isFalse);
        expect(
          title.value,
          const Left<ValueFailure, String>(
            ValueFailure.empty(failedValue: input),
          ),
        );
      });

      test('Scenario: Пустое название — пустая строка', () {
        expect(CardTitle('').isValid(), isFalse);
        expect(
          CardTitle('').value,
          const Left<ValueFailure, String>(ValueFailure.empty(failedValue: '')),
        );
      });

      test('Requirement: Название и описание — длина названия 1 и 100', () {
        final one = CardTitle('  Я  ');
        expect(one.getOrCrash(), 'Я');
        expect(one.getOrCrash().length, 1);

        final hundred = 'а' * 100;
        final title = CardTitle('  $hundred  ');

        expect(hundred.length, 100);
        expect(title.isValid(), isTrue);
        expect(title.getOrCrash(), hundred);
        expect(title.getOrCrash().length, 100);
        expect(title, CardTitle(hundred));
      });

      test('Requirement: Название и описание — длина названия 101', () {
        final input = 'а' * 101;
        final title = CardTitle(input);

        expect(input.length, 101);
        expect(title.isValid(), isFalse);
        expect(
          title.value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: input, maxLength: 100),
          ),
        );

        final padded = ' $input ';
        expect(
          CardTitle(padded).value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: padded, maxLength: 100),
          ),
        );
      });

      test('Requirement: Название и описание — '
          'String.length названия считает UTF-16 code units', () {
        const emoji = '😀';
        final atLimit = emoji * 50;
        final tooLong = '$atLimit.';

        expect(emoji.length, 2);
        expect(atLimit.length, 100);
        expect(tooLong.length, 101);
        expect(CardTitle('  $atLimit  ').getOrCrash(), atLimit);
        expect(CardTitle(emoji).getOrCrash(), emoji);
        expect(
          CardTitle(tooLong).value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: tooLong, maxLength: 100),
          ),
        );
      });

      test('Requirement: Название и описание — trim краёв названия', () {
        expect(
          CardTitle('  Позвонить  клиенту  ').getOrCrash(),
          'Позвонить  клиенту',
        );
      });

      test('Requirement: Название и описание — fromTrustedString', () {
        const stored = 'Позвонить';
        final trusted = CardTitle.fromTrustedString(stored);

        expect(trusted.getOrCrash(), stored);
        expect(trusted, CardTitle(stored));
        expect(CardTitle.fromTrustedString('  x  ').getOrCrash(), '  x  ');
      });
    },
  );
}
