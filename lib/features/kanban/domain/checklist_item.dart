import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'checklist_item.freezed.dart';

/// One subtask item in a card's checklist.
@freezed
sealed class ChecklistItem with _$ChecklistItem {
  /// Ordered inside a card by `position ASC, id ASC`.
  const factory({
    required UniqueId id,
    required UniqueId cardId,
    required ChecklistItemTitle title,
    required bool isCompleted,
    required Position position,
  }) = _ChecklistItem;
}

/// Unpersisted checklist item supplied when creating a new card.
@freezed
sealed class ChecklistItemDraft with _$ChecklistItemDraft {
  /// Validated [title] and initial completion state [isCompleted].
  const factory({
    required ChecklistItemTitle title,
    @Default(false) bool isCompleted,
  }) = _ChecklistItemDraft;
}
