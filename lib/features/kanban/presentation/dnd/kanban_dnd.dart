import 'package:desks/core/domain/unique_id.dart';
import 'package:flutter/foundation.dart';

/// Board payload for a board grid drag on `/boards`.
///
/// Column/card targets reject this type, and board targets reject column/card
/// payloads. Drop targets look up the board's live index rather than storing a
/// gesture-start index here.
final class BoardDragData {
  /// [boardId] is the board being moved.
  const new({required this.boardId});

  /// Board identity.
  final UniqueId boardId;
}

/// Column payload for a column drag.
///
/// Card targets reject this type, so a column cannot be dropped into a card
/// slot. [sourceIndex] is the index in the full row at gesture start.
final class ColumnDragData {
  /// [listId] is the column being moved.
  const new({required this.listId, required this.sourceIndex});

  /// Column identity.
  final UniqueId listId;

  /// Index in the full row, including this column.
  final int sourceIndex;
}

/// Card payload for a card drag.
///
/// Column targets reject this type. [sourceIndex] is the index in the source
/// column's full card list at gesture start.
final class CardDragData {
  /// [sourceListId] is the column the card is leaving.
  const new({
    required this.cardId,
    required this.sourceListId,
    required this.sourceIndex,
  });

  /// Card identity.
  final UniqueId cardId;

  /// Column that currently holds the card.
  final UniqueId sourceListId;

  /// Index in that column's full card list.
  final int sourceIndex;
}

/// Shown only while a pointer is over an accepted board insertion slot.
const boardInsertionIndicatorKey = ValueKey<String>(
  'board-insertion-indicator',
);

/// Left-half drop target on board [boardId] (inserts before this board).
ValueKey<String> boardDropBeforeKey(String boardId) {
  return ValueKey<String>('board-drop-before-$boardId');
}

/// Right-half drop target on board [boardId] (inserts after this board).
ValueKey<String> boardDropAfterKey(String boardId) {
  return ValueKey<String>('board-drop-after-$boardId');
}

/// Shown only while a pointer is over an accepted insertion slot.
const kanbanInsertionIndicatorKey = ValueKey<String>(
  'kanban-insertion-indicator',
);

/// Hit target for the gap before column [slotIndex] in the full row.
ValueKey<String> columnSlotKey(int slotIndex) {
  return ValueKey<String>('column-slot-$slotIndex');
}

/// Drag handle on the column header. The menu button stays outside it.
ValueKey<String> columnHandleKey(String listId) {
  return ValueKey<String>('column-handle-$listId');
}

/// Hit target for the gap before card [slotIndex] in [listId].
ValueKey<String> cardSlotKey(String listId, int slotIndex) {
  return ValueKey<String>('card-slot-$listId-$slotIndex');
}

/// Whole-column drop target used when [listId] has no cards.
ValueKey<String> emptyColumnKey(String listId) {
  return ValueKey<String>('empty-column-$listId');
}

/// Accent strip shown at the top of a colored column.
ValueKey<String> columnColorStripKey(String listId) {
  return ValueKey<String>('column-color-strip-$listId');
}

/// Accent strip shown on the left edge of a colored card.
ValueKey<String> cardColorStripKey(String cardId) {
  return ValueKey<String>('card-color-strip-$cardId');
}

/// Checklist progress pill shown at the bottom of a card tile.
ValueKey<String> cardChecklistBadgeKey(String cardId) {
  return ValueKey<String>('card-checklist-badge-$cardId');
}

/// Checklist item payload for a drag inside `CardChecklistSection`.
final class ChecklistItemDragData {
  /// [itemId] is the item being reordered from [sourceIndex] in the full list.
  const new({required this.itemId, required this.sourceIndex});

  /// Checklist item identity.
  final UniqueId itemId;

  /// Index in the full checklist at gesture start.
  final int sourceIndex;
}

/// Shown only while a pointer is over an accepted checklist insertion slot.
const checklistInsertionIndicatorKey = ValueKey<String>(
  'checklist-insertion-indicator',
);

/// Drag handle key for checklist item [itemId].
ValueKey<String> checklistItemHandleKey(String itemId) {
  return ValueKey<String>('checklist-item-handle-$itemId');
}

/// Drop slot key before checklist item [slotIndex] in the full list.
ValueKey<String> checklistItemSlotKey(int slotIndex) {
  return ValueKey<String>('checklist-item-slot-$slotIndex');
}

/// Insertion index in the container that does not include the dragged item.
///
/// For the same container, a slot after the source shifts left by one because
/// the source still occupies a place in the full list. Another container
/// already excludes the item, so [slotIndex] is the index as-is.
int targetIndexForSlot({
  required int slotIndex,
  required int sourceIndex,
  required bool sameContainer,
}) {
  if (!sameContainer) {
    return slotIndex;
  }
  if (slotIndex > sourceIndex) {
    return slotIndex - 1;
  }
  return slotIndex;
}

/// True when the drop would put the item back where it already is.
bool isNoOpDrop({
  required int slotIndex,
  required int sourceIndex,
  required bool sameContainer,
}) {
  if (!sameContainer) {
    return false;
  }
  return targetIndexForSlot(
        slotIndex: slotIndex,
        sourceIndex: sourceIndex,
        sameContainer: true,
      ) ==
      sourceIndex;
}
