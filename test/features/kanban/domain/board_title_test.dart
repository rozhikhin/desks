import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';

void main() {
  group('openspec/specs/kanban/boards.md — Requirement: Название', () {
    test('Scenario: Пустое название — строка из пробелов', () {
      const input = '   ';
      final title = BoardTitle(input);

      expect(input.trim(), isEmpty);
      expect(title.isValid(), isFalse);
      expect(
        title.value,
        const Left<ValueFailure, String>(
          ValueFailure.empty(failedValue: input),
        ),
      );
      expect(title.getOrCrash, throwsA(isA<UnexpectedValueError<String>>()));
    });

    test('Scenario: Пустое название — пустая строка и крайние переносы', () {
      expect(BoardTitle('').isValid(), isFalse);
      expect(
        BoardTitle('').value,
        const Left<ValueFailure, String>(ValueFailure.empty(failedValue: '')),
      );

      const newlines = ' \n\t ';
      final title = BoardTitle(newlines);
      expect(newlines.trim(), isEmpty);
      expect(
        title.value,
        const Left<ValueFailure, String>(
          ValueFailure.empty(failedValue: newlines),
        ),
      );
    });

    test('Scenario: Слишком длинное название — 101 символ', () {
      final input = 'а' * 101;
      final title = BoardTitle(input);

      expect(input.length, 101);
      expect(title.isValid(), isFalse);
      expect(
        title.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: input, maxLength: 100),
        ),
      );
    });

    test('Scenario: Слишком длинное название — 101 символ после trim', () {
      final core = 'а' * 101;
      final input = '  $core  ';
      final title = BoardTitle(input);

      expect(core.length, 101);
      expect(input.length, greaterThan(101));
      expect(title.isValid(), isFalse);
      expect(
        title.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: input, maxLength: 100),
        ),
      );
    });

    test('Requirement: Название — длина 1 и 100 после trim', () {
      final one = BoardTitle('  Я  ');
      expect(one.isValid(), isTrue);
      expect(one.getOrCrash(), 'Я');
      expect(one.getOrCrash().length, 1);
      expect(one.value, const Right<ValueFailure, String>('Я'));

      final hundred = 'а' * 100;
      final padded = '  $hundred  ';
      final title = BoardTitle(padded);

      expect(hundred.length, 100);
      expect(padded.length, greaterThan(100));
      expect(title.isValid(), isTrue);
      expect(title.getOrCrash(), hundred);
      expect(title.getOrCrash().length, 100);
      expect(title, BoardTitle(hundred));
    });

    test(
      'Requirement: Название — trim краёв, внутренние пробелы сохраняются',
      () {
        const input = '  Работа  дома  ';
        final title = BoardTitle(input);

        expect(title.isValid(), isTrue);
        expect(title.getOrCrash(), 'Работа  дома');
        expect(title.value, const Right<ValueFailure, String>('Работа  дома'));
      },
    );

    test('Requirement: Название — String.length считает UTF-16 code units', () {
      const emoji = '😀';
      expect(emoji.length, 2);

      final atLimit = emoji * 50;
      final tooLong = '$atLimit.';

      expect(atLimit.length, 100);
      expect(tooLong.length, 101);

      final valid = BoardTitle('  $atLimit  ');
      expect(valid.isValid(), isTrue);
      expect(valid.getOrCrash(), atLimit);
      expect(valid.getOrCrash().length, 100);
      expect(BoardTitle(emoji).getOrCrash(), emoji);

      final invalid = BoardTitle(tooLong);
      expect(invalid.isValid(), isFalse);
      expect(
        invalid.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: tooLong, maxLength: 100),
        ),
      );
    });

    test('Requirement: Название — fromTrustedString не проверяет повторно', () {
      const stored = 'Работа';
      final trusted = BoardTitle.fromTrustedString(stored);

      expect(trusted.isValid(), isTrue);
      expect(trusted.getOrCrash(), stored);
      expect(trusted.value, const Right<ValueFailure, String>(stored));
      expect(trusted, BoardTitle(stored));

      const raw = '  Not-Revalidated  ';
      final unread = BoardTitle.fromTrustedString(raw);
      expect(unread.isValid(), isTrue);
      expect(unread.getOrCrash(), raw);
      expect(unread, isNot(equals(BoardTitle(raw))));
    });
  });
}
