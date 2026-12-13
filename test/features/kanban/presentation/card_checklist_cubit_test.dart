import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const _cardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174002',
);
const _item1Id = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174010',
);
const _item2Id = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174011',
);

ChecklistItem _item(
  UniqueId id,
  String title, {
  bool isCompleted = false,
  double position = 1024,
}) {
  return ChecklistItem(
    id: id,
    cardId: _cardId,
    title: ChecklistItemTitle.fromTrustedString(title),
    isCompleted: isCompleted,
    position: Position.fromTrustedDouble(position),
  );
}

void main() {
  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс (CardChecklistCubit)', () {
    blocTest<CardChecklistCubit, CardChecklistState>(
      'addItem, toggleItem, updateItemTitle, deleteItem обновляют прогресс',
      build: () => CardChecklistCubit(
        initialItems: const <ChecklistItem>[],
        onAdd: (title) async => Right(_item(_item1Id, title.trim())),
        onToggle: ({required itemId, required isCompleted}) async =>
            const Right(unit),
        onUpdateTitle: ({required itemId, required title}) async =>
            const Right(unit),
        onDelete: (_) async => const Right(unit),
      ),
      act: (cubit) async {
        expect(await cubit.addItem('  Сборка  '), isTrue);
        expect(await cubit.toggleItem(_item1Id, isCompleted: true), isTrue);
        expect(await cubit.updateItemTitle(_item1Id, 'Сборка .deb'), isTrue);
        expect(await cubit.deleteItem(_item1Id), isTrue);
      },
      expect: () => [
        const CardChecklistState(items: <ChecklistItem>[], isMutating: true),
        CardChecklistState(items: [_item(_item1Id, 'Сборка')]),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка', isCompleted: true)],
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка', isCompleted: true)],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка .deb', isCompleted: true)],
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка .deb', isCompleted: true)],
          isMutating: true,
        ),
        const CardChecklistState(items: <ChecklistItem>[]),
      ],
    );

    blocTest<CardChecklistCubit, CardChecklistState>(
      'при Left возвращает false, сохраняет items без изменений и ставит '
      'failure',
      build: () => CardChecklistCubit(
        initialItems: [_item(_item1Id, 'Сборка')],
        onAdd: (_) async => const Left(KanbanFailure.emptyChecklistItemTitle()),
        onToggle: ({required itemId, required isCompleted}) async =>
            const Left(KanbanFailure.databaseFailure()),
        onUpdateTitle: ({required itemId, required title}) async =>
            const Left(KanbanFailure.checklistItemTitleTooLong()),
        onDelete: (_) async =>
            const Left(KanbanFailure.checklistItemNotFound()),
      ),
      act: (cubit) async {
        expect(await cubit.addItem('   '), isFalse);
        expect(await cubit.toggleItem(_item1Id, isCompleted: true), isFalse);
        expect(await cubit.updateItemTitle(_item1Id, 'x' * 201), isFalse);
        expect(await cubit.deleteItem(_item1Id), isFalse);
        cubit.clearFailure();
      },
      expect: () => [
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          failure: const KanbanFailure.emptyChecklistItemTitle(),
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          failure: const KanbanFailure.databaseFailure(),
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          failure: const KanbanFailure.checklistItemTitleTooLong(),
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          isMutating: true,
        ),
        CardChecklistState(
          items: [_item(_item1Id, 'Сборка')],
          failure: const KanbanFailure.checklistItemNotFound(),
        ),
        CardChecklistState(items: [_item(_item1Id, 'Сборка')]),
      ],
    );

    test('блокирует параллельные мутации и игнорирует syncItems во время '
        'isMutating, а затем применяет в состоянии покоя', () async {
      final gate = Completer<Either<KanbanFailure, ChecklistItem>>();
      var addCalls = 0;
      final cubit = CardChecklistCubit(
        initialItems: const <ChecklistItem>[],
        onAdd: (_) {
          addCalls++;
          return gate.future;
        },
        onToggle: ({required itemId, required isCompleted}) async =>
            const Right(unit),
        onUpdateTitle: ({required itemId, required title}) async =>
            const Right(unit),
        onDelete: (_) async => const Right(unit),
      );
      addTearDown(cubit.close);

      final firstFuture = cubit.addItem('Первый');
      expect(cubit.state.isMutating, isTrue);

      // Concurrent mutation and external snapshot sync are ignored while busy.
      expect(await cubit.addItem('Второй'), isFalse);
      expect(await cubit.toggleItem(_item1Id, isCompleted: true), isFalse);
      cubit.syncItems([_item(_item2Id, 'Снапшот')]);
      expect(cubit.state.items, isEmpty);
      expect(addCalls, 1);

      final created = _item(_item1Id, 'Первый');
      gate.complete(Right(created));
      expect(await firstFuture, isTrue);
      expect(cubit.state.isMutating, isFalse);
      expect(cubit.state.items, [created]);

      // Once idle, syncItems applies snapshot and addItem deduplicates by id.
      final updated = _item(_item1Id, 'Первый', isCompleted: true);
      cubit.syncItems([updated, _item(_item2Id, 'Второй', position: 2048)]);
      expect(cubit.state.items, hasLength(2));
      expect(cubit.state.progress.label, '1/2');
    });

    test('сбрасывает isMutating в finally при исключении и безопасен после '
        'close()', () async {
      var shouldThrow = true;
      final cubit = CardChecklistCubit(
        initialItems: [_item(_item1Id, 'Сборка')],
        onAdd: (title) async {
          if (shouldThrow) {
            throw StateError('boom');
          }
          return Right(_item(_item2Id, title));
        },
        onToggle: ({required itemId, required isCompleted}) async =>
            const Right(unit),
        onUpdateTitle: ({required itemId, required title}) async =>
            const Right(unit),
        onDelete: (_) async => const Right(unit),
      );
      addTearDown(cubit.close);

      await expectLater(cubit.addItem('Первый'), throwsStateError);
      expect(cubit.state.isMutating, isFalse);

      shouldThrow = false;
      expect(await cubit.addItem('Второй'), isTrue);
      expect(cubit.state.items, hasLength(2));

      await cubit.close();
      expect(await cubit.addItem('После закрытия'), isFalse);
      expect(await cubit.toggleItem(_item1Id, isCompleted: true), isFalse);
      expect(await cubit.updateItemTitle(_item1Id, 'Новое'), isFalse);
      expect(await cubit.deleteItem(_item1Id), isFalse);
    });
  });
}
