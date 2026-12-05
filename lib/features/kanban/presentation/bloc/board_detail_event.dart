import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';

part 'board_detail_event.freezed.dart';

/// One reorder or card move. Both variants share a single bloc handler so
/// `sequential()` queues them together.
@freezed
sealed class BoardOrderAction with _$BoardOrderAction {
  /// Move [listId] to [targetIndex] among the other columns.
  const factory reorderLists({
    required UniqueId listId,
    required int targetIndex,
  }) = BoardReorderLists;

  /// Move [cardId] to [targetIndex] in [targetListId] (without the card).
  const factory moveCard({
    required UniqueId cardId,
    required UniqueId targetListId,
    required int targetIndex,
  }) = BoardMoveCard;
}

/// Inputs for the open-board screen.
@freezed
sealed class BoardDetailEvent with _$BoardDetailEvent {
  /// Subscribes to one board owned by [ownerId].
  const factory started({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) = BoardDetailStarted;

  /// Asks to append a column. Ignored while a create is already running.
  const factory createListRequested({required String title}) =
      BoardDetailCreateListRequested;

  /// Asks to append a card to [listId]. Ignored while a create is running.
  const factory createCardRequested({
    required UniqueId listId,
    required String title,
    required String description,
  }) = BoardDetailCreateCardRequested;

  /// Clears a stale new-column dialog failure when the dialog opens or closes.
  const factory listFailureCleared() = BoardDetailListFailureCleared;

  /// Clears a stale new-card dialog failure when the dialog opens or closes.
  const factory cardFailureCleared() = BoardDetailCardFailureCleared;

  /// Asks to rename the open board. Ignored while a rename is running.
  const factory renameBoardRequested({required String title}) =
      BoardDetailRenameBoardRequested;

  /// Clears a stale rename-board dialog failure when opened or closed.
  const factory boardRenameFailureCleared() =
      BoardDetailBoardRenameFailureCleared;

  /// Asks to delete the open board. Ignored while a delete is running.
  const factory deleteBoardRequested() = BoardDetailDeleteBoardRequested;

  /// Clears a stale delete-board dialog failure when opened or closed.
  const factory boardDeleteFailureCleared() =
      BoardDetailBoardDeleteFailureCleared;

  /// Asks to rename [listId]. Ignored while a rename is already running.
  const factory renameListRequested({
    required UniqueId listId,
    required String title,
  }) = BoardDetailRenameListRequested;

  /// Clears a stale rename-column dialog failure when opened or closed.
  const factory listRenameFailureCleared() =
      BoardDetailListRenameFailureCleared;

  /// Asks to delete [listId]. Ignored while a delete is already running.
  const factory deleteListRequested({required UniqueId listId}) =
      BoardDetailDeleteListRequested;

  /// Clears a stale delete-column dialog failure when opened or closed.
  const factory listDeleteFailureCleared() =
      BoardDetailListDeleteFailureCleared;

  /// Asks to save edits to [cardId]. Ignored while an update is running.
  const factory updateCardRequested({
    required UniqueId cardId,
    required String title,
    required String description,
  }) = BoardDetailUpdateCardRequested;

  /// Clears a stale edit-card dialog failure when opened or closed.
  const factory cardUpdateFailureCleared() =
      BoardDetailCardUpdateFailureCleared;

  /// Asks to delete [cardId]. Ignored while a delete is already running.
  const factory deleteCardRequested({required UniqueId cardId}) =
      BoardDetailDeleteCardRequested;

  /// Clears a stale delete-card dialog failure when opened or closed.
  const factory cardDeleteFailureCleared() =
      BoardDetailCardDeleteFailureCleared;

  /// Queues a column reorder or a card move on the shared sequential handler.
  const factory orderActionRequested(BoardOrderAction action) =
      BoardDetailOrderActionRequested;
}
