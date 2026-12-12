import 'package:desks/core/domain/unique_id.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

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

  /// Queues a column reorder or a card move on the shared sequential handler.
  const factory orderActionRequested(BoardOrderAction action) =
      BoardDetailOrderActionRequested;

  /// Clears a stale `moveFailure` banner after another board mutation succeeds.
  const factory moveFailureCleared() = BoardDetailMoveFailureCleared;

  /// Marks the open board deleted so the page exits cleanly to `/boards`.
  const factory boardDeletedMarked() = BoardDetailBoardDeletedMarked;
}
