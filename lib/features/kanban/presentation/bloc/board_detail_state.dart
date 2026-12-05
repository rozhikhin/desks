import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';

part 'board_detail_state.freezed.dart';

/// Open board plus the board, column, and card dialogs.
///
/// [notFound] is set only when watchBoard emits
/// [KanbanFailure.boardNotFound]. [boardDeleted] is set when deleting the
/// open board succeeds so navigation back to `/boards` does not race with
/// the watchBoard stream. Dialog failures stay in their dialog fields.
/// Nonces increment on success; stream updates preserve active dialogs.
/// [moveFailure] is the last failed reorder or card move. It is cleared when
/// the next order action starts so a repeated failure is delivered again.
@freezed
sealed class BoardDetailState with _$BoardDetailState {
  /// Initial state is loading, with no board and no dialog submission.
  const factory({
    @Default(true) bool isLoading,
    BoardDetail? detail,
    @Default(false) bool notFound,
    @Default(false) bool boardDeleted,
    KanbanFailure? loadFailure,
    KanbanFailure? moveFailure,
    @Default(false) bool isRenamingBoard,
    KanbanFailure? boardRenameFailure,
    @Default(0) int boardRenamedNonce,
    @Default(false) bool isDeletingBoard,
    KanbanFailure? boardDeleteFailure,
    @Default(false) bool isSubmittingList,
    KanbanFailure? listFailure,
    @Default(0) int listCreatedNonce,
    @Default(false) bool isRenamingList,
    KanbanFailure? listRenameFailure,
    @Default(0) int listRenamedNonce,
    @Default(false) bool isDeletingList,
    KanbanFailure? listDeleteFailure,
    @Default(0) int listDeletedNonce,
    @Default(false) bool isSubmittingCard,
    KanbanFailure? cardFailure,
    @Default(0) int cardCreatedNonce,
    @Default(false) bool isUpdatingCard,
    KanbanFailure? cardUpdateFailure,
    @Default(0) int cardUpdatedNonce,
    @Default(false) bool isDeletingCard,
    KanbanFailure? cardDeleteFailure,
    @Default(0) int cardDeletedNonce,
  }) = _BoardDetailState;
}
