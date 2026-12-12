import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'board_detail_state.freezed.dart';

/// Open-board snapshot and ordering state for `/boards/:boardId`.
///
/// [notFound] is set only when `watchBoard` emits
/// [KanbanFailure.boardNotFound]. [boardDeleted] is set when deleting the
/// open board succeeds so navigation back to `/boards` does not race with
/// the `watchBoard` stream. [moveFailure] is cleared when the next order action
/// starts or after a board mutation dialog succeeds.
@freezed
sealed class BoardDetailState with _$BoardDetailState {
  /// Initial state is loading, with no board snapshot.
  const factory({
    @Default(true) bool isLoading,
    BoardDetail? detail,
    @Default(false) bool notFound,
    @Default(false) bool boardDeleted,
    KanbanFailure? loadFailure,
    KanbanFailure? moveFailure,
  }) = _BoardDetailState;
}
