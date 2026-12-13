import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'today_board.freezed.dart';

/// Domain constants and matching rules for the virtual «Сегодня» board.
abstract final class TodayBoardRules {
  /// Display title of the system virtual board.
  static const String boardTitle = 'Сегодня';

  /// Fixed red color (`#B04632`) for the tile and AppBar of «Сегодня».
  static const String boardColorHex = BoardColor.redHex;

  /// Canonical Russian title of columns aggregated into «Сегодня».
  static const String inProgressListTitle = 'В работе';

  static final String _normalizedInProgressTitle = inProgressListTitle
      .toLowerCase();

  /// Matches column titles equal to «В работе» case-insensitively after trim.
  ///
  /// Evaluated in Dart because SQLite `LOWER()` / `COLLATE NOCASE` only fold
  /// ASCII and do not fold Cyrillic characters.
  static bool isInProgressListTitle(String title) {
    return title.trim().toLowerCase() == _normalizedInProgressTitle;
  }
}

/// One source-board column on the virtual «Сегодня» board.
@freezed
sealed class TodayBoardColumn with _$TodayBoardColumn {
  /// [board] is the source user board; [cards] are its in-progress cards.
  const factory({required Board board, required List<KanbanCard> cards}) =
      _TodayBoardColumn;
}

/// Reactive projection of all in-progress cards across a user's boards.
@freezed
sealed class TodayBoard with _$TodayBoard {
  /// [columns] are ordered by source board `position ASC, id ASC` and include
  /// only boards that have at least one card in «В работе».
  const factory({required List<TodayBoardColumn> columns}) = _TodayBoard;

  const new _();

  /// Whether the user has no cards in «В работе» on any board.
  bool get isEmpty => columns.isEmpty;
}
