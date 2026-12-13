import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'board.freezed.dart';

/// A board owned by one user.
///
/// [createdAt] is UTC. [position] is finite and strictly positive.
@freezed
sealed class Board with _$Board {
  const factory({
    required UniqueId id,
    required UniqueId ownerId,
    required BoardTitle title,
    required BoardColor color,
    required Position position,
    required DateTime createdAt,
  }) = _Board;
}
