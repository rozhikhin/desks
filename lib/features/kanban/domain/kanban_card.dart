import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'kanban_card.freezed.dart';

/// A card in one column.
///
/// [createdAt] is UTC. Saving text does not change [position], [listId],
/// [color], or [createdAt]. [color] is optional (`null` means default styling).
@freezed
sealed class KanbanCard with _$KanbanCard {
  const factory({
    required UniqueId id,
    required UniqueId listId,
    required CardTitle title,
    required CardDescription description,
    required Position position,
    required DateTime createdAt,
    BoardColor? color,
    @Default(<ChecklistItem>[]) List<ChecklistItem> checklistItems,
  }) = _KanbanCard;

  const new _();

  /// Derived completion progress across [checklistItems].
  ChecklistProgress get checklistProgress =>
      ChecklistProgress.fromItems(checklistItems);
}
