import 'package:trello_clone/core/database/app_database.dart' as db;
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';

/// Maps a stored board row to the domain entity.
Board toDomainBoard(db.Board row) {
  return Board(
    id: UniqueId.fromTrustedString(row.id),
    ownerId: UniqueId.fromTrustedString(row.ownerId),
    title: BoardTitle.fromTrustedString(row.title),
    color: BoardColor.fromTrustedString(row.colorHex),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );
}

/// Maps a stored column row to the domain entity.
BoardList toDomainBoardList(db.BoardList row) {
  return BoardList(
    id: UniqueId.fromTrustedString(row.id),
    boardId: UniqueId.fromTrustedString(row.boardId),
    title: ListTitle.fromTrustedString(row.title),
    position: Position.fromTrustedDouble(row.position),
  );
}

/// Maps a stored card row to the domain entity.
KanbanCard toDomainKanbanCard(db.Card row) {
  return KanbanCard(
    id: UniqueId.fromTrustedString(row.id),
    listId: UniqueId.fromTrustedString(row.listId),
    title: CardTitle.fromTrustedString(row.title),
    description: CardDescription.fromTrustedString(row.description),
    position: Position.fromTrustedDouble(row.position),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );
}
