import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';

part 'board.freezed.dart';

/// A board owned by one user.
///
/// [createdAt] is UTC. Boards have no manual position.
@freezed
sealed class Board with _$Board {
  const factory({
    required UniqueId id,
    required UniqueId ownerId,
    required BoardTitle title,
    required BoardColor color,
    required DateTime createdAt,
  }) = _Board;
}
