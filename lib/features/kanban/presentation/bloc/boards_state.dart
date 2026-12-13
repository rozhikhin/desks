import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'boards_state.freezed.dart';

/// Board list state for `/boards`.
///
/// [boards] keeps the repository order (`position ASC, id ASC`).
@freezed
sealed class BoardsState with _$BoardsState {
  /// Initial state is loading with no boards.
  const factory({
    @Default(true) bool isLoading,
    @Default(<Board>[]) List<Board> boards,
    @Default(false) bool showTodayBoard,
    KanbanFailure? loadFailure,
    KanbanFailure? reorderFailure,
    SettingsFailure? preferencesFailure,
  }) = _BoardsState;
}
