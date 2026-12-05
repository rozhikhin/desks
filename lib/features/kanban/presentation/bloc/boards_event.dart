import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';

part 'boards_event.freezed.dart';

/// Inputs for the board-list screen.
@freezed
sealed class BoardsEvent with _$BoardsEvent {
  /// Subscribes to the boards of [ownerId].
  const factory started(UniqueId ownerId) = BoardsStarted;

  /// Asks to create a board. Ignored while a create is already running.
  const factory createBoardRequested({
    required String title,
    required String colorHex,
  }) = BoardsCreateBoardRequested;

  /// Clears a stale create-dialog failure when the dialog opens or closes.
  const factory submitFailureCleared() = BoardsSubmitFailureCleared;

  /// Asks to rename [boardId]. Ignored while a rename is already running.
  const factory renameBoardRequested({
    required UniqueId boardId,
    required String title,
  }) = BoardsRenameBoardRequested;

  /// Clears a stale rename-dialog failure when the dialog opens or closes.
  const factory renameFailureCleared() = BoardsRenameFailureCleared;

  /// Asks to delete [boardId]. Ignored while a delete is already running.
  const factory deleteBoardRequested({required UniqueId boardId}) =
      BoardsDeleteBoardRequested;

  /// Clears a stale delete-dialog failure when the dialog opens or closes.
  const factory deleteFailureCleared() = BoardsDeleteFailureCleared;
}
