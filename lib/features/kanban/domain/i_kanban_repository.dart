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
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:fpdart/fpdart.dart';

/// Persistence for boards, columns, and cards.
///
/// Methods take domain value objects. [reorderBoards], [reorderLists],
/// [moveCard], and [reorderChecklistItems] take `targetIndex` in the container
/// without the dragged item: the implementation reads neighbors, renumbers
/// when the gap is below `0.001`, and writes in one SQLite transaction.
///
/// Ownership: a missing or foreign board is [KanbanFailure.boardNotFound];
/// a missing column or a column from another board is
/// [KanbanFailure.listNotFound]; a missing card or a card from another
/// board is [KanbanFailure.cardNotFound]; a missing checklist item or an item
/// from another card is [KanbanFailure.checklistItemNotFound].
abstract interface class IKanbanRepository {
  /// Boards of [ownerId], ordered by `position ASC, id ASC`.
  Stream<Either<KanbanFailure, List<Board>>> watchBoards(UniqueId ownerId);

  /// All boards owned by [ownerId] (`position ASC, id ASC`) and each board's
  /// columns (`position ASC, id ASC`). Never includes the virtual «Сегодня».
  Future<Either<KanbanFailure, List<BoardWithLists>>> listBoardsWithLists(
    UniqueId ownerId,
  );

  /// Reactive projection of all cards in «В работе» columns across real boards
  /// owned by [ownerId].
  Stream<Either<KanbanFailure, TodayBoard>> watchTodayBoard(UniqueId ownerId);

  /// Creates a board for [ownerId] at the beginning (`targetIndex = 0`).
  Future<Either<KanbanFailure, Board>> createBoard({
    required UniqueId ownerId,
    required BoardTitle title,
    required BoardColor color,
  });

  /// Moves [boardId] to [targetIndex] among the other boards of [ownerId].
  Future<Either<KanbanFailure, Unit>> reorderBoards({
    required UniqueId ownerId,
    required UniqueId boardId,
    required int targetIndex,
  });

  /// Changes only the title of a board owned by [ownerId].
  Future<Either<KanbanFailure, Unit>> renameBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required BoardTitle title,
  });

  /// Changes only the color of a board owned by [ownerId].
  Future<Either<KanbanFailure, Unit>> updateBoardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required BoardColor color,
  });

  /// Deletes a board and, by cascade, its columns and cards.
  Future<Either<KanbanFailure, Unit>> deleteBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  });

  /// Board, columns, and cards for the board screen.
  ///
  /// A missing or foreign board emits [KanbanFailure.boardNotFound].
  Stream<Either<KanbanFailure, BoardDetail>> watchBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  });

  /// Appends a column to the board owned by [ownerId].
  Future<Either<KanbanFailure, BoardList>> createList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required ListTitle title,
  });

  /// Changes only the title of a column on this board.
  Future<Either<KanbanFailure, Unit>> renameList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required ListTitle title,
  });

  /// Sets or clears (`null`) the color of a column on this board.
  Future<Either<KanbanFailure, Unit>> updateListColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required BoardColor? color,
  });

  /// Deletes a column and, by cascade, its cards.
  Future<Either<KanbanFailure, Unit>> deleteList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
  });

  /// Moves [listId] to [targetIndex] among the other columns of the board.
  Future<Either<KanbanFailure, Unit>> reorderLists({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required int targetIndex,
  });

  /// Appends a card to [listId] on the board owned by [ownerId], optionally
  /// inserting initial [checklistItems] in the same transaction.
  Future<Either<KanbanFailure, KanbanCard>> createCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required CardTitle title,
    required CardDescription description,
    List<ChecklistItemDraft> checklistItems = const <ChecklistItemDraft>[],
  });

  /// Changes the title and description. Position, column, color, and time stay.
  Future<Either<KanbanFailure, Unit>> updateCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required CardTitle title,
    required CardDescription description,
  });

  /// Sets or clears (`null`) the color of a card on this board.
  Future<Either<KanbanFailure, Unit>> updateCardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required BoardColor? color,
  });

  /// Deletes one card. Neighbor positions are not recalculated.
  Future<Either<KanbanFailure, Unit>> deleteCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
  });

  /// Moves [cardId] to [targetIndex] in [targetListId] on the same board.
  Future<Either<KanbanFailure, Unit>> moveCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId targetListId,
    required int targetIndex,
  });

  /// Moves [cardId] from [sourceBoardId] to the end of [targetListId] on
  /// [targetBoardId] owned by [ownerId].
  Future<Either<KanbanFailure, Unit>> moveCardToBoard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  });

  /// Copies [cardId] from [sourceBoardId] to the end of [targetListId] on
  /// [targetBoardId] owned by [ownerId], generating a new id and timestamp
  /// and cloning all checklist items.
  Future<Either<KanbanFailure, KanbanCard>> copyCard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  });

  /// Appends a checklist item to [cardId] on [boardId] owned by [ownerId].
  Future<Either<KanbanFailure, ChecklistItem>> addChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required ChecklistItemTitle title,
  });

  /// Sets [isCompleted] on checklist item [itemId] of [cardId] on [boardId].
  Future<Either<KanbanFailure, Unit>> toggleChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required bool isCompleted,
  });

  /// Updates only [title] on checklist item [itemId] of [cardId] on [boardId].
  Future<Either<KanbanFailure, Unit>> updateChecklistItemTitle({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required ChecklistItemTitle title,
  });

  /// Deletes checklist item [itemId] of [cardId] on [boardId].
  Future<Either<KanbanFailure, Unit>> deleteChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
  });

  /// Moves checklist item [itemId] to [targetIndex] among the other items of
  /// [cardId] on [boardId].
  Future<Either<KanbanFailure, Unit>> reorderChecklistItems({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required int targetIndex,
  });
}
