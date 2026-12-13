import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'today_board_state.freezed.dart';

/// State for the virtual «Сегодня» board (`/boards/today`).
@freezed
sealed class TodayBoardState with _$TodayBoardState {
  /// Initial state is loading until both streams emit their first snapshot.
  const factory({
    @Default(true) bool isLoading,
    @Default(false) bool isDisabled,
    TodayBoard? board,
    KanbanFailure? loadFailure,
    SettingsFailure? preferencesFailure,
  }) = _TodayBoardState;
}
