import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';

void main() {
  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    test('Scenario: Первая колонка — название «Сделать» после trim', () {
      final title = ListTitle('  Сделать  ');

      expect(title.isValid(), isTrue);
      expect(title.getOrCrash(), 'Сделать');
      expect(title.value, const Right<ValueFailure, String>('Сделать'));
      expect(title, ListTitle('Сделать'));
    });
  });

  group('openspec/specs/kanban/lists.md — '
      'Requirement: название колонки (1..100, String.length)', () {
    test('Scenario: пустое название — пробелы и пустая строка', () {
      const spaces = '   ';
      final blank = ListTitle(spaces);

      expect(blank.isValid(), isFalse);
      expect(
        blank.value,
        const Left<ValueFailure, String>(
          ValueFailure.empty(failedValue: spaces),
        ),
      );
      expect(ListTitle('').isValid(), isFalse);
      expect(
        ListTitle('').value,
        const Left<ValueFailure, String>(ValueFailure.empty(failedValue: '')),
      );
    });

    test('Requirement: название колонки — длина 1 и 100', () {
      expect(ListTitle('Я').getOrCrash(), 'Я');
      expect(ListTitle('Я').getOrCrash().length, 1);

      final hundred = 'а' * 100;
      final title = ListTitle(' $hundred ');

      expect(hundred.length, 100);
      expect(title.isValid(), isTrue);
      expect(title.getOrCrash(), hundred);
      expect(title.getOrCrash().length, 100);
    });

    test('Requirement: название колонки — длина 101', () {
      final input = 'а' * 101;
      final title = ListTitle(input);

      expect(input.length, 101);
      expect(title.isValid(), isFalse);
      expect(
        title.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: input, maxLength: 100),
        ),
      );

      final padded = '  $input  ';
      expect(
        ListTitle(padded).value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: padded, maxLength: 100),
        ),
      );
    });

    test('Requirement: название колонки — '
        'String.length считает UTF-16 code units', () {
      const emoji = '😀';
      final atLimit = emoji * 50;
      final tooLong = '$atLimit.';

      expect(emoji.length, 2);
      expect(atLimit.length, 100);
      expect(tooLong.length, 101);
      expect(ListTitle(atLimit).getOrCrash(), atLimit);
      expect(ListTitle(emoji).isValid(), isTrue);
      expect(
        ListTitle(tooLong).value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: tooLong, maxLength: 100),
        ),
      );
    });

    test('Requirement: название колонки — trim краёв', () {
      expect(ListTitle('  В   работе  ').getOrCrash(), 'В   работе');
    });

    test('Requirement: название колонки — fromTrustedString', () {
      const stored = 'Сделать';
      final trusted = ListTitle.fromTrustedString(stored);

      expect(trusted.getOrCrash(), stored);
      expect(trusted, ListTitle(stored));

      const raw = '  Not-Revalidated  ';
      expect(ListTitle.fromTrustedString(raw).getOrCrash(), raw);
    });
  });
}
