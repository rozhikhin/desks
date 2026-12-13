import 'package:desks/core/domain/failure.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/kanban/boards.md, lists.md, cards.md — '
      'Requirement: Тексты ошибок', () {
    test('Scenario: 11 вариантов KanbanFailure', () {
      const failures = <KanbanFailure>[
        KanbanFailure.emptyTitle(),
        KanbanFailure.titleTooLong(),
        KanbanFailure.descriptionTooLong(),
        KanbanFailure.invalidColor(),
        KanbanFailure.boardNotFound(),
        KanbanFailure.listNotFound(),
        KanbanFailure.cardNotFound(),
        KanbanFailure.emptyChecklistItemTitle(),
        KanbanFailure.checklistItemTitleTooLong(),
        KanbanFailure.checklistItemNotFound(),
        KanbanFailure.databaseFailure(),
      ];

      expect(failures, hasLength(11));
      for (final failure in failures) {
        expect(failure, isA<Failure>());
      }

      for (var i = 0; i < failures.length; i++) {
        for (var j = i + 1; j < failures.length; j++) {
          expect(failures[i], isNot(equals(failures[j])));
        }
      }

      expect(
        const KanbanFailure.emptyTitle(),
        const KanbanFailure.emptyTitle(),
      );
      expect(
        const KanbanFailure.descriptionTooLong(),
        const KanbanFailure.descriptionTooLong(),
      );
      expect(
        const KanbanFailure.databaseFailure().hashCode,
        const KanbanFailure.databaseFailure().hashCode,
      );
    });
  });
}
