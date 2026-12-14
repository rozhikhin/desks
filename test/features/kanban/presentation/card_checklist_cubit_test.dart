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
const _item3Id = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174012',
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
        onReorder: ({required itemId, required targetIndex}) async =>
            const Right(unit),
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
        onReorder: ({required itemId, required targetIndex}) async =>
            const Left(KanbanFailure.databaseFailure()),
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
        onReorder: ({required itemId, required targetIndex}) async =>
            const Right(unit),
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
        onReorder: ({required itemId, required targetIndex}) async =>
            const Right(unit),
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
      expect(await cubit.reorderItem(_item1Id, 0), isFalse);
    });

    blocTest<CardChecklistCubit, CardChecklistState>(
      'reorderItem применяет оптимистичный порядок при успехе и откатывает '
      'при ошибке с failure',
      build: () {
        var failNext = false;
        return CardChecklistCubit(
          initialItems: [
            _item(_item1Id, 'A'),
            _item(_item2Id, 'B', position: 2048),
            _item(_item3Id, 'C', position: 3072),
          ],
          onAdd: (_) async => const Left(KanbanFailure.databaseFailure()),
          onToggle: ({required itemId, required isCompleted}) async =>
              const Right(unit),
          onUpdateTitle: ({required itemId, required title}) async =>
              const Right(unit),
          onDelete: (_) async => const Right(unit),
          onReorder: ({required itemId, required targetIndex}) async {
            if (failNext) {
              return const Left(KanbanFailure.databaseFailure());
            }
            failNext = true;
            return const Right(unit);
          },
        );
      },
      act: (cubit) async {
        // No-op & out of range do not emit or call callback.
        expect(await cubit.reorderItem(_item1Id, 0), isFalse);
        expect(await cubit.reorderItem(_item1Id, 3), isFalse);
        // Valid move C -> 0 succeeds.
        expect(await cubit.reorderItem(_item3Id, 0), isTrue);
        // Next move A -> 0 fails and rolls back to [C, A, B].
        expect(await cubit.reorderItem(_item1Id, 0), isFalse);
      },
      expect: () => [
        CardChecklistState(
          items: [
            _item(_item3Id, 'C', position: 3072),
            _item(_item1Id, 'A'),
            _item(_item2Id, 'B', position: 2048),
          ],
          isMutating: true,
        ),
        CardChecklistState(
          items: [
            _item(_item3Id, 'C', position: 3072),
            _item(_item1Id, 'A'),
            _item(_item2Id, 'B', position: 2048),
          ],
        ),
        CardChecklistState(
          items: [
            _item(_item1Id, 'A'),
            _item(_item3Id, 'C', position: 3072),
            _item(_item2Id, 'B', position: 2048),
          ],
          isMutating: true,
        ),
        CardChecklistState(
          items: [
            _item(_item3Id, 'C', position: 3072),
            _item(_item1Id, 'A'),
            _item(_item2Id, 'B', position: 2048),
          ],
          failure: const KanbanFailure.databaseFailure(),
        ),
      ],
    );

    test('reorderItem откатывает items при исключении и блокирует параллельные '
        'мутации', () async {
      final gate = Completer<Either<KanbanFailure, Unit>>();
      var calls = 0;
      final cubit = CardChecklistCubit(
        initialItems: [
          _item(_item1Id, 'A'),
          _item(_item2Id, 'B', position: 2048),
        ],
        onAdd: (_) async => const Left(KanbanFailure.databaseFailure()),
        onToggle: ({required itemId, required isCompleted}) async =>
            const Right(unit),
        onUpdateTitle: ({required itemId, required title}) async =>
            const Right(unit),
        onDelete: (_) async => const Right(unit),
        onReorder: ({required itemId, required targetIndex}) {
          calls++;
          if (calls == 1) {
            return gate.future;
          }
          throw StateError('reorder failed');
        },
      );
      addTearDown(cubit.close);

      final first = cubit.reorderItem(_item2Id, 0);
      expect(cubit.state.isMutating, isTrue);
      expect(cubit.state.items.map((e) => e.id).toList(), [_item2Id, _item1Id]);
      expect(await cubit.reorderItem(_item1Id, 0), isFalse);
      cubit.syncItems([_item(_item1Id, 'A')]);
      expect(calls, 1);

      gate.complete(const Right(unit));
      expect(await first, isTrue);
      expect(cubit.state.isMutating, isFalse);

      await expectLater(cubit.reorderItem(_item1Id, 0), throwsStateError);
      expect(cubit.state.isMutating, isFalse);
      expect(cubit.state.items.map((e) => e.id).toList(), [_item2Id, _item1Id]);
    });

    test('CardChecklistCubit.draft поддерживает полный цикл черновика и '
        'валидацию без SQLite', () async {
      final cubit = CardChecklistCubit.draft();
      addTearDown(cubit.close);

      expect(await cubit.addItem('   '), isFalse);
      expect(
        cubit.state.failure,
        const KanbanFailure.emptyChecklistItemTitle(),
      );

      expect(await cubit.addItem('а' * 201), isFalse);
      expect(
        cubit.state.failure,
        const KanbanFailure.checklistItemTitleTooLong(),
      );

      expect(await cubit.addItem('  Сборка  '), isTrue);
      expect(await cubit.addItem('Тесты'), isTrue);
      expect(await cubit.addItem('PDF'), isTrue);
      expect(cubit.state.items.map((e) => e.title.getOrCrash()).toList(), [
        'Сборка',
        'Тесты',
        'PDF',
      ]);

      final firstId = cubit.state.items[0].id;
      final thirdId = cubit.state.items[2].id;

      expect(await cubit.toggleItem(firstId, isCompleted: true), isTrue);
      expect(cubit.state.progress.label, '1/3');

      expect(await cubit.updateItemTitle(thirdId, '  '), isFalse);
      expect(
        cubit.state.failure,
        const KanbanFailure.emptyChecklistItemTitle(),
      );

      expect(await cubit.updateItemTitle(thirdId, ' Обновить PDF '), isTrue);
      expect(await cubit.reorderItem(thirdId, 0), isTrue);
      expect(cubit.state.items.map((e) => e.title.getOrCrash()).toList(), [
        'Обновить PDF',
        'Сборка',
        'Тесты',
      ]);

      expect(await cubit.deleteItem(firstId), isTrue);
      expect(cubit.state.progress.label, '0/2');
    });
  });
}
