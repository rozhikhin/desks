import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';

part 'boards_state.freezed.dart';

/// Board list plus the create-dialog submission.
///
/// [boards] keeps the repository order (`created_at DESC, id ASC`).
/// [createdNonce] increments on a successful create so an open dialog can
/// close without treating a watchBoards update as success.
/// [isSubmitting] and [submitFailure] survive those updates.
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
  }) = _BoardsState;
}
