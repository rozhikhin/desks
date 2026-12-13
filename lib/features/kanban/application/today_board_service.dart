import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:fpdart/fpdart.dart';

/// Reactive projection of the virtual «Сегодня» board for the signed-in user.
///
/// Not `final`: presentation tests implement it with mocktail.
class TodayBoardService {
  /// The only collaborator is [IKanbanRepository].
  new(this._repository);

  final IKanbanRepository _repository;

  /// Forwards [IKanbanRepository.watchTodayBoard].
  Stream<Either<KanbanFailure, TodayBoard>> watchTodayBoard(UniqueId ownerId) {
    return _repository.watchTodayBoard(ownerId);
  }
}
