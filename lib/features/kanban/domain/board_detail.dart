import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'board_detail.freezed.dart';

/// One column and its cards in read order (`position ASC, id ASC`).
@freezed
sealed class BoardListWithCards with _$BoardListWithCards {
  const factory({required BoardList list, required List<KanbanCard> cards}) =
      _BoardListWithCards;
}

/// Board screen projection: the board and its ordered columns.
@freezed
sealed class BoardDetail with _$BoardDetail {
  const factory({
    required Board board,
    required List<BoardListWithCards> lists,
  }) = _BoardDetail;
}

/// Board and its ordered columns (`position ASC, id ASC`) for card transfer
/// target selection.
@freezed
sealed class BoardWithLists with _$BoardWithLists {
  const factory({required Board board, required List<BoardList> lists}) =
      _BoardWithLists;
}
