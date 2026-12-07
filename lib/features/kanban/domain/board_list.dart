import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'board_list.freezed.dart';

/// A column on one board. Columns have no `createdAt`.
///
/// [position] orders the column. Reading sorts `position ASC, id ASC`.
@freezed
sealed class BoardList with _$BoardList {
  const factory({
    required UniqueId id,
    required UniqueId boardId,
    required ListTitle title,
    required Position position,
  }) = _BoardList;
}
