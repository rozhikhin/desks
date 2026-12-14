import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/kanban/application/kanban_validation.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:fpdart/fpdart.dart';

/// Unvalidated checklist item input when creating a new card.
typedef ChecklistItemInput = ({String title, bool isCompleted});

/// Open-board reads and column and card changes.
///
/// Not `final`: presentation tests implement it with mocktail.
/// Every operation is implemented, including [reorderLists], [moveCard], and
/// [reorderChecklistItems].
class BoardDetailService {
  /// The only collaborator is [IKanbanRepository].
  new(this._repository);

  final IKanbanRepository _repository;

  /// Forwards [IKanbanRepository.watchBoard].
  Stream<Either<KanbanFailure, BoardDetail>> watchBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) {
    return _repository.watchBoard(ownerId: ownerId, boardId: boardId);
  }

  /// Forwards [IKanbanRepository.listBoardsWithLists].
  Future<Either<KanbanFailure, List<BoardWithLists>>> listBoardsWithLists(
    UniqueId ownerId,
  ) {
    return _repository.listBoardsWithLists(ownerId);
  }

  /// Validates [title], then [IKanbanRepository.createList].
  ///
  /// [ValueFailure.empty] is [KanbanFailure.emptyTitle].
  /// [ValueFailure.exceedingLength] is [KanbanFailure.titleTooLong].
  /// Either failure returns without calling the repository.
  Future<Either<KanbanFailure, BoardList>> createList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required String title,
  }) {
    final listTitle = ListTitle(title);
    final titleFailure = failureForTitle(listTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, BoardList>>.syncValue(
        Left(titleFailure),
      );
    }

    return _repository.createList(
      ownerId: ownerId,
      boardId: boardId,
      title: listTitle,
    );
  }

  /// Validates [title], then [IKanbanRepository.renameList].
  ///
  /// [ValueFailure.empty] is [KanbanFailure.emptyTitle].
  /// [ValueFailure.exceedingLength] is [KanbanFailure.titleTooLong].
  /// Either failure returns without calling the repository. The column
  /// position stays on the stored row.
  Future<Either<KanbanFailure, Unit>> renameList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required String title,
  }) {
    final listTitle = ListTitle(title);
    final titleFailure = failureForTitle(listTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(Left(titleFailure));
    }

    return _repository.renameList(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
      title: listTitle,
    );
  }

  /// Validates [colorHex] (when non-null), then
  /// [IKanbanRepository.updateListColor].
  ///
  /// Passing `null` clears the column color. Any non-null value outside
  /// [BoardColor.palette] fails with [KanbanFailure.invalidColor] without
  /// calling the repository.
  Future<Either<KanbanFailure, Unit>> updateListColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required String? colorHex,
  }) {
    final BoardColor? color;
    if (colorHex == null) {
      color = null;
    } else {
      color = BoardColor(colorHex);
      final colorFailure = failureForColor(color.value);
      if (colorFailure != null) {
        return Future<Either<KanbanFailure, Unit>>.syncValue(
          Left(colorFailure),
        );
      }
    }

    return _repository.updateListColor(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
      color: color,
    );
  }

  /// Forwards [IKanbanRepository.deleteList].
  Future<Either<KanbanFailure, Unit>> deleteList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
  }) {
    return _repository.deleteList(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
    );
  }

  /// Forwards [IKanbanRepository.reorderLists].
  ///
  /// [targetIndex] is the insertion index among the other columns.
  Future<Either<KanbanFailure, Unit>> reorderLists({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required int targetIndex,
  }) {
    return _repository.reorderLists(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
      targetIndex: targetIndex,
    );
  }

  /// Validates [title], then [description], then each entry in
  /// [checklistItems], then [IKanbanRepository.createCard].
  ///
  /// Title failures win over a description or checklist item that is invalid;
  /// description failures win over invalid checklist items. Validation
  /// failures return without calling the repository.
  Future<Either<KanbanFailure, KanbanCard>> createCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required String title,
    required String description,
    List<ChecklistItemInput> checklistItems = const <ChecklistItemInput>[],
  }) {
    final cardTitle = CardTitle(title);
    final titleFailure = failureForTitle(cardTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, KanbanCard>>.syncValue(
        Left(titleFailure),
      );
    }

    final cardDescription = CardDescription(description);
    final descriptionFailure = failureForDescription(cardDescription.value);
    if (descriptionFailure != null) {
      return Future<Either<KanbanFailure, KanbanCard>>.syncValue(
        Left(descriptionFailure),
      );
    }

    final drafts = <ChecklistItemDraft>[];
    for (final item in checklistItems) {
      final itemTitle = ChecklistItemTitle(item.title);
      final itemFailure = failureForChecklistItemTitle(itemTitle.value);
      if (itemFailure != null) {
        return Future<Either<KanbanFailure, KanbanCard>>.syncValue(
          Left(itemFailure),
        );
      }
      drafts.add(
        ChecklistItemDraft(title: itemTitle, isCompleted: item.isCompleted),
      );
    }

    return _repository.createCard(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
      title: cardTitle,
      description: cardDescription,
      checklistItems: drafts,
    );
  }

  /// Validates [title], then [description], then
  /// [IKanbanRepository.updateCard].
  ///
  /// Title failures win over a description that is also too long.
  /// [ValueFailure.exceedingLength] on the description is
  /// [KanbanFailure.descriptionTooLong]. Validation failures return
  /// without calling the repository. Position, column, and `created_at`
  /// stay on the stored card.
  Future<Either<KanbanFailure, Unit>> updateCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required String title,
    required String description,
  }) {
    final cardTitle = CardTitle(title);
    final titleFailure = failureForTitle(cardTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(Left(titleFailure));
    }

    final cardDescription = CardDescription(description);
    final descriptionFailure = failureForDescription(cardDescription.value);
    if (descriptionFailure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(
        Left(descriptionFailure),
      );
    }

    return _repository.updateCard(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      title: cardTitle,
      description: cardDescription,
    );
  }

  /// Validates [colorHex] (when non-null), then
  /// [IKanbanRepository.updateCardColor].
  ///
  /// Passing `null` clears the card color. Any non-null value outside
  /// [BoardColor.palette] fails with [KanbanFailure.invalidColor] without
  /// calling the repository.
  Future<Either<KanbanFailure, Unit>> updateCardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required String? colorHex,
  }) {
    final BoardColor? color;
    if (colorHex == null) {
      color = null;
    } else {
      color = BoardColor(colorHex);
      final colorFailure = failureForColor(color.value);
      if (colorFailure != null) {
        return Future<Either<KanbanFailure, Unit>>.syncValue(
          Left(colorFailure),
        );
      }
    }

    return _repository.updateCardColor(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      color: color,
    );
  }

  /// Forwards [IKanbanRepository.deleteCard].
  Future<Either<KanbanFailure, Unit>> deleteCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
  }) {
    return _repository.deleteCard(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
    );
  }

  /// Forwards [IKanbanRepository.moveCard].
  ///
  /// [targetIndex] is the insertion index in [targetListId] without [cardId]
  /// when the card stays in that column.
  Future<Either<KanbanFailure, Unit>> moveCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId targetListId,
    required int targetIndex,
  }) {
    return _repository.moveCard(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      targetListId: targetListId,
      targetIndex: targetIndex,
    );
  }

  /// Forwards [IKanbanRepository.moveCardToBoard].
  Future<Either<KanbanFailure, Unit>> moveCardToBoard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  }) {
    return _repository.moveCardToBoard(
      ownerId: ownerId,
      sourceBoardId: sourceBoardId,
      cardId: cardId,
      targetBoardId: targetBoardId,
      targetListId: targetListId,
    );
  }

  /// Forwards [IKanbanRepository.copyCard].
  Future<Either<KanbanFailure, KanbanCard>> copyCard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  }) {
    return _repository.copyCard(
      ownerId: ownerId,
      sourceBoardId: sourceBoardId,
      cardId: cardId,
      targetBoardId: targetBoardId,
      targetListId: targetListId,
    );
  }

  /// Validates [title], then [IKanbanRepository.addChecklistItem].
  Future<Either<KanbanFailure, ChecklistItem>> addChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required String title,
  }) {
    final itemTitle = ChecklistItemTitle(title);
    final failure = failureForChecklistItemTitle(itemTitle.value);
    if (failure != null) {
      return Future<Either<KanbanFailure, ChecklistItem>>.syncValue(
        Left(failure),
      );
    }
    return _repository.addChecklistItem(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      title: itemTitle,
    );
  }

  /// Forwards [IKanbanRepository.toggleChecklistItem].
  Future<Either<KanbanFailure, Unit>> toggleChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required bool isCompleted,
  }) {
    return _repository.toggleChecklistItem(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      itemId: itemId,
      isCompleted: isCompleted,
    );
  }

  /// Validates [title], then [IKanbanRepository.updateChecklistItemTitle].
  Future<Either<KanbanFailure, Unit>> updateChecklistItemTitle({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required String title,
  }) {
    final itemTitle = ChecklistItemTitle(title);
    final failure = failureForChecklistItemTitle(itemTitle.value);
    if (failure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(Left(failure));
    }
    return _repository.updateChecklistItemTitle(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      itemId: itemId,
      title: itemTitle,
    );
  }

  /// Forwards [IKanbanRepository.deleteChecklistItem].
  Future<Either<KanbanFailure, Unit>> deleteChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
  }) {
    return _repository.deleteChecklistItem(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      itemId: itemId,
    );
  }

  /// Forwards [IKanbanRepository.reorderChecklistItems].
  ///
  /// [targetIndex] is the insertion index among the other checklist items.
  Future<Either<KanbanFailure, Unit>> reorderChecklistItems({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required int targetIndex,
  }) {
    return _repository.reorderChecklistItems(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
      itemId: itemId,
      targetIndex: targetIndex,
    );
  }
}
