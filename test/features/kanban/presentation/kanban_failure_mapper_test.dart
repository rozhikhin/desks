import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/kanban — Requirement: Тексты ошибок', () {
    test('все 11 вариантов KanbanFailure', () {
      final expected = <KanbanFailure, String>{
        const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
        const KanbanFailure.titleTooLong():
            'Название не может быть длиннее 100 символов',
        const KanbanFailure.descriptionTooLong():
            'Описание не может быть длиннее 2000 символов',
        const KanbanFailure.invalidColor(): 'Выберите цвет из палитры',
        const KanbanFailure.boardNotFound(): 'Доска не найдена',
        const KanbanFailure.listNotFound(): 'Колонка не найдена',
        const KanbanFailure.cardNotFound(): 'Карточка не найдена',
        const KanbanFailure.emptyChecklistItemTitle():
            'Текст пункта чек-листа не может быть пустым',
        const KanbanFailure.checklistItemTitleTooLong():
            'Текст пункта чек-листа не может быть длиннее 200 символов',
        const KanbanFailure.checklistItemNotFound():
            'Пункт чек-листа не найден',
        const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
      };

      expect(expected, hasLength(11));
      for (final entry in expected.entries) {
        expect(mapKanbanFailureToMessage(entry.key), entry.value);
      }
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Цвет', () {
    test('палитра в порядке BoardColor.palette и с подписями из таблицы', () {
      expect(
        boardPalette.map((entry) => entry.hex).toList(),
        BoardColor.palette,
      );
      expect(boardPalette.map((entry) => entry.label).toList(), const [
        'Синий',
        'Оранжевый',
        'Зелёный',
        'Красный',
        'Фиолетовый',
        'Розовый',
        'Лаймовый',
        'Голубой',
      ]);
      expect(boardPalette, hasLength(8));
      for (final entry in boardPalette) {
        expect(entry.color, colorFromBoardHex(entry.hex));
      }
      expect(colorFromBoardHex('#0079BF'), const Color(0xFF0079BF));
      expect(colorFromBoardHex('#519839'), const Color(0xFF519839));
      expect(colorFromBoardHex(''), const Color(0xFF0079BF));
      expect(colorFromBoardHex('blue'), const Color(0xFF0079BF));
      expect(colorFromBoardHex('#GGGGGG'), const Color(0xFF0079BF));
      expect(colorFromBoardHex('#123'), const Color(0xFF0079BF));
    });
  });
}
