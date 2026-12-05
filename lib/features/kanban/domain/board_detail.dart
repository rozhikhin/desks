import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';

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
