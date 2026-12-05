import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';

part 'boards_state.freezed.dart';

/// Board list plus the create, rename, and delete dialogs.
///
/// [boards] keeps the repository order (`created_at DESC, id ASC`).
/// [createdNonce], [renamedNonce], and [deletedNonce] increment on success
/// so an open dialog can close without treating a watchBoards update as
/// success. Dialog submission flags and failures survive those updates.
@freezed
sealed class BoardsState with _$BoardsState {
  /// Initial state is loading, with no boards and no dialog submission.
  const factory({
    @Default(true) bool isLoading,
    @Default(<Board>[]) List<Board> boards,
    KanbanFailure? loadFailure,
    @Default(false) bool isSubmitting,
    KanbanFailure? submitFailure,
    @Default(0) int createdNonce,
    @Default(false) bool isRenaming,
    KanbanFailure? renameFailure,
    @Default(0) int renamedNonce,
    @Default(false) bool isDeleting,
    KanbanFailure? deleteFailure,
    @Default(0) int deletedNonce,
  }) = _BoardsState;
}
