import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cardId = UniqueId.fromTrustedString(
    '123e4567-e89b-42d3-a456-426614174002',
  );

  ChecklistItem item(String id, {required bool completed}) {
    return ChecklistItem(
      id: UniqueId.fromTrustedString(id),
      cardId: cardId,
      title: ChecklistItemTitle.fromTrustedString('Пункт'),
      isCompleted: completed,
      position: Position.fromTrustedDouble(1024),
    );
  }

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс (ChecklistProgress)', () {
    test('пустой чек-лист -> 0/0, isEmpty, !isCompleted, ratio 0.0', () {
      final progress = ChecklistProgress.fromItems(const <ChecklistItem>[]);
      expect(progress, ChecklistProgress.empty);
      expect(progress.completedCount, 0);
      expect(progress.totalCount, 0);
      expect(progress.isEmpty, isTrue);
      expect(progress.isNotEmpty, isFalse);
      expect(progress.isCompleted, isFalse);
      expect(progress.ratio, 0.0);
      expect(progress.label, '0/0');
    });

    test('частично выполненный чек-лист -> 2/5, ratio 0.4, !isCompleted', () {
      final progress = ChecklistProgress.fromItems([
        item('00000000-0000-4000-8000-000000000001', completed: true),
        item('00000000-0000-4000-8000-000000000002', completed: false),
        item('00000000-0000-4000-8000-000000000003', completed: true),
        item('00000000-0000-4000-8000-000000000004', completed: false),
        item('00000000-0000-4000-8000-000000000005', completed: false),
      ]);
      expect(progress.completedCount, 2);
      expect(progress.totalCount, 5);
      expect(progress.isEmpty, isFalse);
      expect(progress.isNotEmpty, isTrue);
      expect(progress.isCompleted, isFalse);
      expect(progress.ratio, 0.4);
      expect(progress.label, '2/5');
    });

    test('полностью выполненный чек-лист -> 3/3, isCompleted, ratio 1.0', () {
      final progress = ChecklistProgress.fromItems([
        item('00000000-0000-4000-8000-000000000001', completed: true),
        item('00000000-0000-4000-8000-000000000002', completed: true),
        item('00000000-0000-4000-8000-000000000003', completed: true),
      ]);
      expect(progress.completedCount, 3);
      expect(progress.totalCount, 3);
      expect(progress.isCompleted, isTrue);
      expect(progress.ratio, 1.0);
      expect(progress.label, '3/3');
    });

    test('равенство, hashCode и toString', () {
      const a = ChecklistProgress(completedCount: 1, totalCount: 2);
      const b = ChecklistProgress(completedCount: 1, totalCount: 2);
      const c = ChecklistProgress(completedCount: 2, totalCount: 2);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(equals(c)));
      expect(
        a.toString(),
        'ChecklistProgress(completedCount: 1, totalCount: 2)',
      );
    });
  });
}
