import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';

part 'board_detail_state.freezed.dart';

/// Open board plus the column and card dialogs.
///
/// [notFound] is set only when watchBoard emits
/// [KanbanFailure.boardNotFound]. A create that returns the same failure
/// stays in [listFailure] or [cardFailure] so the dialog can show it.
/// [listCreatedNonce] and [cardCreatedNonce] increment on success.
/// Stream updates keep the in-flight flags and dialog failures.
@freezed
sealed class BoardDetailState with _$BoardDetailState {
  /// Initial state is loading, with no board and no dialog submission.
  const factory({
    @Default(true) bool isLoading,
    BoardDetail? detail,
    @Default(false) bool notFound,
    KanbanFailure? loadFailure,
    @Default(false) bool isSubmittingList,
    KanbanFailure? listFailure,
    @Default(0) int listCreatedNonce,
    @Default(false) bool isSubmittingCard,
    KanbanFailure? cardFailure,
    @Default(0) int cardCreatedNonce,
  }) = _BoardDetailState;
}
