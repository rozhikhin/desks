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
}
