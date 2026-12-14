import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ownerId = UniqueId.fromTrustedString(
    '550e8400-e29b-41d4-a716-446655440000',
  );
  const boardId = UniqueId.fromTrustedString(
    '123e4567-e89b-42d3-a456-426614174000',
  );
  const listId = UniqueId.fromTrustedString(
    '123e4567-e89b-42d3-a456-426614174001',
  );
  const cardId = UniqueId.fromTrustedString(
    '123e4567-e89b-42d3-a456-426614174002',
  );

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    test('Scenario: Успешное создание — поля Board', () {
      final createdAt = DateTime.utc(2026, 12, 5, 12);
      final title = BoardTitle.fromTrustedString('Работа');
      final color = BoardColor.fromTrustedString('#519839');
      final position = Position.fromTrustedDouble(1024);
      final board = Board(
        id: boardId,
        ownerId: ownerId,
        title: title,
        color: color,
        position: position,
        createdAt: createdAt,
      );
      final same = Board(
        id: boardId,
        ownerId: ownerId,
        title: title,
        color: color,
        position: position,
        createdAt: createdAt,
      );

      expect(createdAt.isUtc, isTrue);
      expect(board, same);
      expect(board.hashCode, same.hashCode);
      expect(board.id, boardId);
      expect(board.ownerId, ownerId);
      expect(board.title.getOrCrash(), 'Работа');
      expect(board.color.getOrCrash(), '#519839');
      expect(board.position, position);
      expect(board.createdAt, createdAt);

      final renamed = board.copyWith(
        title: BoardTitle.fromTrustedString('Дом'),
      );
      expect(renamed.title.getOrCrash(), 'Дом');
      expect(renamed.color, color);
      expect(renamed.createdAt, createdAt);
      expect(renamed.ownerId, ownerId);
      expect(renamed, isNot(equals(board)));

      expect(
        board.copyWith(
          createdAt: createdAt.add(const Duration(milliseconds: 1)),
        ),
        isNot(equals(board)),
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    test('Scenario: Первая колонка — поля BoardList без createdAt', () {
      final title = ListTitle.fromTrustedString('Сделать');
      final position = Position.fromTrustedDouble(1024);
      final list = BoardList(
        id: listId,
        boardId: boardId,
        title: title,
        position: position,
      );
      final same = BoardList(
        id: listId,
        boardId: boardId,
        title: title,
        position: position,
      );

      expect(list, same);
      expect(list.hashCode, same.hashCode);
      expect(list.id, listId);
      expect(list.boardId, boardId);
      expect(list.title.getOrCrash(), 'Сделать');
      expect(list.position.getOrCrash(), 1024);
      expect(list.color, isNull);
      expect(
        list.copyWith(title: ListTitle.fromTrustedString('В работе')),
        isNot(equals(list)),
      );
      expect(
        list.copyWith(position: Position.fromTrustedDouble(2048)),
        isNot(equals(list)),
      );
      final colored = list.copyWith(
        color: BoardColor.fromTrustedString('#D29034'),
      );
      expect(colored.color?.getOrCrash(), '#D29034');
      expect(colored, isNot(equals(list)));
      expect(colored.copyWith(color: null), list);
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    test('Scenario: Первая карточка колонки — поля KanbanCard', () {
      final createdAt = DateTime.utc(2026, 12, 5, 12, 1);
      final card = KanbanCard(
        id: cardId,
        listId: listId,
        title: CardTitle.fromTrustedString('Позвонить'),
        description: CardDescription.fromTrustedString(''),
        position: Position.fromTrustedDouble(1024),
        createdAt: createdAt,
      );
      final same = KanbanCard(
        id: cardId,
        listId: listId,
        title: CardTitle.fromTrustedString('Позвонить'),
        description: CardDescription.fromTrustedString(''),
        position: Position.fromTrustedDouble(1024),
        createdAt: createdAt,
      );

      expect(createdAt.isUtc, isTrue);
      expect(card, same);
      expect(card.hashCode, same.hashCode);
      expect(card.id, cardId);
      expect(card.listId, listId);
      expect(card.title.getOrCrash(), 'Позвонить');
      expect(card.description.getOrCrash(), '');
      expect(card.position.getOrCrash(), 1024);
      expect(card.createdAt, createdAt);
      expect(card.color, isNull);

      final edited = card.copyWith(
        title: CardTitle.fromTrustedString('Позвонить клиенту'),
        description: CardDescription.fromTrustedString('До пятницы'),
      );
      expect(edited.title.getOrCrash(), 'Позвонить клиенту');
      expect(edited.description.getOrCrash(), 'До пятницы');
      expect(edited.position, card.position);
      expect(edited.listId, card.listId);
      expect(edited.createdAt, card.createdAt);
      expect(edited, isNot(equals(card)));

      final colored = card.copyWith(
        color: BoardColor.fromTrustedString('#B04632'),
      );
      expect(colored.color?.getOrCrash(), '#B04632');
      expect(colored, isNot(equals(card)));
      expect(colored.copyWith(color: null), card);

      const itemId = UniqueId.fromTrustedString(
        '123e4567-e89b-42d3-a456-426614174010',
      );
      final item = ChecklistItem(
        id: itemId,
        cardId: cardId,
        title: ChecklistItemTitle.fromTrustedString('Сборка'),
        isCompleted: true,
        position: Position.fromTrustedDouble(1024),
      );
      expect(card.checklistItems, isEmpty);
      expect(card.checklistProgress, ChecklistProgress.empty);
      final withChecklist = card.copyWith(checklistItems: [item]);
      expect(withChecklist.checklistItems, [item]);
      expect(
        withChecklist.checklistProgress,
        const ChecklistProgress(completedCount: 1, totalCount: 1),
      );

      final draft = ChecklistItemDraft(
        title: ChecklistItemTitle.fromTrustedString('Черновик'),
      );
      expect(draft.isCompleted, isFalse);
      expect(draft.copyWith(isCompleted: true).isCompleted, isTrue);
    });
  });

  group('openspec/specs/kanban — агрегат чтения BoardDetail', () {
    test('BoardDetail содержит Board и BoardListWithCards', () {
      final createdAt = DateTime.utc(2026, 12, 5, 12);
      final board = Board(
        id: boardId,
        ownerId: ownerId,
        title: BoardTitle.fromTrustedString('Работа'),
        color: BoardColor.fromTrustedString('#519839'),
        position: Position.fromTrustedDouble(1024),
        createdAt: createdAt,
      );
      final list = BoardList(
        id: listId,
        boardId: boardId,
        title: ListTitle.fromTrustedString('Сделать'),
        position: Position.fromTrustedDouble(1024),
      );
      final card = KanbanCard(
        id: cardId,
        listId: listId,
        title: CardTitle.fromTrustedString('Позвонить'),
        description: CardDescription.fromTrustedString(''),
        position: Position.fromTrustedDouble(1024),
        createdAt: createdAt,
      );
      final column = BoardListWithCards(list: list, cards: [card]);
      final detail = BoardDetail(board: board, lists: [column]);
      final same = BoardDetail(
        board: board,
        lists: [
          BoardListWithCards(list: list, cards: [card]),
        ],
      );

      expect(detail, same);
      expect(detail.hashCode, same.hashCode);
      expect(detail.board, board);
      expect(detail.lists, hasLength(1));
      expect(detail.lists.single.list, list);
      expect(detail.lists.single.cards, [card]);
      expect(detail.lists.single.cards.single.title.getOrCrash(), 'Позвонить');
      expect(BoardDetail(board: board, lists: const []), isNot(equals(detail)));
      expect(
        detail.copyWith(lists: const []),
        BoardDetail(board: board, lists: const []),
      );

      final summary = BoardWithLists(board: board, lists: [list]);
      expect(summary.board, board);
      expect(summary.lists, [list]);
      expect(
        summary.copyWith(lists: const []),
        BoardWithLists(board: board, lists: const []),
      );
    });
  });
}
