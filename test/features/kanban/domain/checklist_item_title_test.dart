import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс (ChecklistItemTitle)', () {
    test('maxLength == 200', () {
      expect(ChecklistItemTitle.maxLength, 200);
    });

    test('успешное создание с trim и поддержкой кириллицы и 200 символов', () {
      final trimmed = ChecklistItemTitle('  Проверить сборку  \n\t');
      expect(trimmed.isValid(), isTrue);
      expect(trimmed.getOrCrash(), 'Проверить сборку');

      final one = ChecklistItemTitle('А');
      expect(one.getOrCrash(), 'А');

      final exactMax = '  ${'б' * 200}  ';
      final maxVo = ChecklistItemTitle(exactMax);
      expect(maxVo.isValid(), isTrue);
      expect(maxVo.getOrCrash(), 'б' * 200);
    });

    test('пустая строка и строка из пробелов -> ValueFailure.empty', () {
      for (final raw in const ['', '   ', '\t\n ']) {
        final vo = ChecklistItemTitle(raw);
        expect(vo.isValid(), isFalse);
        expect(
          vo.value,
          Left<ValueFailure, String>(ValueFailure.empty(failedValue: raw)),
        );
        expect(vo.getOrCrash, throwsA(isA<UnexpectedValueError<String>>()));
      }
    });

    test('длиннее 200 символов после trim -> ValueFailure.exceedingLength', () {
      final tooLong = ' ${'а' * 201} ';
      final vo = ChecklistItemTitle(tooLong);
      expect(vo.isValid(), isFalse);
      expect(
        vo.value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(failedValue: tooLong, maxLength: 200),
        ),
      );
    });

    test('fromTrustedString не валидирует заново и сохраняет равенство', () {
      final a = ChecklistItemTitle.fromTrustedString('Готовый пункт');
      final b = ChecklistItemTitle('Готовый пункт');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.getOrCrash(), 'Готовый пункт');
    });
  });
}
