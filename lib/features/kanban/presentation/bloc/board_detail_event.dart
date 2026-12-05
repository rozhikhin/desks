import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';

part 'board_detail_event.freezed.dart';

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
}
