import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';

void main() {
  group(
    'openspec/specs/kanban/cards.md — Requirement: Название и описание',
    () {
      test('Scenario: Пустое описание', () {
        final description = CardDescription('');

        expect(description.isValid(), isTrue);
        expect(description.getOrCrash(), '');
        expect(description.value, const Right<ValueFailure, String>(''));
        expect(description.getOrCrash().length, 0);
      });

      test(
        'Scenario: Пустое описание — строка из пробелов становится пустой',
        () {
          const spaces = '   ';
          final description = CardDescription(spaces);

          expect(spaces.trim(), isEmpty);
          expect(description.isValid(), isTrue);
          expect(description.getOrCrash(), '');
          expect(description.value, const Right<ValueFailure, String>(''));

          const newlines = ' \n\t\n ';
          expect(CardDescription(newlines).getOrCrash(), '');
        },
      );

      test('Requirement: Название и описание — '
          'trim краёв сохраняет внутренние переводы строк', () {
        const input = ' \nстрока 1\n\nстрока 2 \n';
        final description = CardDescription(input);

        expect(description.isValid(), isTrue);
        expect(description.getOrCrash(), 'строка 1\n\nстрока 2');
        expect(
          description.value,
          const Right<ValueFailure, String>('строка 1\n\nстрока 2'),
        );
        expect(description.getOrCrash().contains('\n\n'), isTrue);
      });

      test('Scenario: Длинное описание — 2000 символов допустимо', () {
        final body = 'а' * 2000;
        final input = '  $body  ';
        final description = CardDescription(input);

        expect(body.length, 2000);
        expect(input.length, greaterThan(2000));
        expect(description.isValid(), isTrue);
        expect(description.getOrCrash(), body);
        expect(description.getOrCrash().length, 2000);
      });

      test('Scenario: Длинное описание — 2001 символ', () {
        final input = 'а' * 2001;
        final description = CardDescription(input);

        expect(input.length, 2001);
        expect(description.isValid(), isFalse);
        expect(
          description.value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: input, maxLength: 2000),
          ),
        );
      });

      test('Scenario: Длинное описание — 2001 символ после trim', () {
        final core = 'а' * 2001;
        final input = ' $core ';
        final description = CardDescription(input);

        expect(core.length, 2001);
        expect(description.isValid(), isFalse);
        expect(
          description.value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: input, maxLength: 2000),
          ),
        );
      });

      test('Requirement: Название и описание — '
          'String.length описания считает UTF-16 code units', () {
        const emoji = '😀';
        final atLimit = emoji * 1000;
        final tooLong = '$atLimit.';

        expect(emoji.length, 2);
        expect(atLimit.length, 2000);
        expect(tooLong.length, 2001);
        expect(CardDescription(atLimit).getOrCrash(), atLimit);
        expect(
          CardDescription(tooLong).value,
          Left<ValueFailure, String>(
            ValueFailure.exceedingLength(failedValue: tooLong, maxLength: 2000),
          ),
        );
      });

      test('Requirement: Название и описание — fromTrustedString', () {
        const stored = 'До пятницы';
        final trusted = CardDescription.fromTrustedString(stored);

        expect(trusted.getOrCrash(), stored);
        expect(trusted, CardDescription(stored));

        const raw = '  Not-Revalidated\n  ';
        expect(CardDescription.fromTrustedString(raw).getOrCrash(), raw);
        expect(CardDescription.fromTrustedString('').getOrCrash(), '');
      });
    },
  );
}
