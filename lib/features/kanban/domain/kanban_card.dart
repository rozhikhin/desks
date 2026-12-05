import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';

part 'kanban_card.freezed.dart';

/// A card in one column.
///
/// [createdAt] is UTC. Saving text does not change [position], [listId],
/// or [createdAt].
@freezed
sealed class KanbanCard with _$KanbanCard {
  const factory({
    required UniqueId id,
    required UniqueId listId,
    required CardTitle title,
    required CardDescription description,
    required Position position,
    required DateTime createdAt,
  }) = _KanbanCard;
}
