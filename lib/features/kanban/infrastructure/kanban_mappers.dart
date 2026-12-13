import 'package:desks/core/database/app_database.dart' as db;
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';

/// Maps a stored board row to the domain entity.
Board toDomainBoard(db.Board row) {
  return Board(
    id: UniqueId.fromTrustedString(row.id),
    ownerId: UniqueId.fromTrustedString(row.ownerId),
    title: BoardTitle.fromTrustedString(row.title),
    color: BoardColor.fromTrustedString(row.colorHex),
    position: Position.fromTrustedDouble(row.position),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );
}

/// Maps a stored column row to the domain entity.
BoardList toDomainBoardList(db.BoardList row) {
  final colorHex = row.colorHex;
  return BoardList(
    id: UniqueId.fromTrustedString(row.id),
    boardId: UniqueId.fromTrustedString(row.boardId),
    title: ListTitle.fromTrustedString(row.title),
    position: Position.fromTrustedDouble(row.position),
    color: colorHex == null ? null : BoardColor.fromTrustedString(colorHex),
  );
}

/// Maps a stored checklist item row to the domain entity.
ChecklistItem toDomainChecklistItem(db.CardChecklistItemRow row) {
  return ChecklistItem(
    id: UniqueId.fromTrustedString(row.id),
    cardId: UniqueId.fromTrustedString(row.cardId),
    title: ChecklistItemTitle.fromTrustedString(row.title),
    isCompleted: row.isCompleted,
    position: Position.fromTrustedDouble(row.position),
  );
}

/// Maps a stored card row to the domain entity.
KanbanCard toDomainKanbanCard(
  db.Card row, {
  List<ChecklistItem> checklistItems = const <ChecklistItem>[],
}) {
  final colorHex = row.colorHex;
  return KanbanCard(
    id: UniqueId.fromTrustedString(row.id),
    listId: UniqueId.fromTrustedString(row.listId),
    title: CardTitle.fromTrustedString(row.title),
    description: CardDescription.fromTrustedString(row.description),
    position: Position.fromTrustedDouble(row.position),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
    color: colorHex == null ? null : BoardColor.fromTrustedString(colorHex),
    checklistItems: checklistItems,
  );
}
