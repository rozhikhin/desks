import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/kanban/application/kanban_validation.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:fpdart/fpdart.dart';

/// Board list, creation, rename, and deletion for the signed-in user.
///
/// Not `final`: presentation tests implement it with mocktail.
class BoardsService {
  /// The only collaborator is [IKanbanRepository].
  new(this._repository);

  final IKanbanRepository _repository;

  /// Forwards [IKanbanRepository.watchBoards].
  Stream<Either<KanbanFailure, List<Board>>> watchBoards(UniqueId ownerId) {
    return _repository.watchBoards(ownerId);
  }

  /// Validates [title] and [colorHex], then [IKanbanRepository.createBoard].
  ///
  /// [BoardTitle] is first: [ValueFailure.empty] is
  /// [KanbanFailure.emptyTitle], [ValueFailure.exceedingLength] is
  /// [KanbanFailure.titleTooLong]. [BoardColor] is second:
  /// [ValueFailure.invalidValue] is [KanbanFailure.invalidColor].
  /// Either failure returns without calling the repository.
  Future<Either<KanbanFailure, Board>> createBoard({
    required UniqueId ownerId,
    required String title,
    required String colorHex,
  }) {
    final boardTitle = BoardTitle(title);
    final titleFailure = failureForTitle(boardTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, Board>>.syncValue(Left(titleFailure));
    }

    final boardColor = BoardColor(colorHex);
    final colorFailure = failureForColor(boardColor.value);
    if (colorFailure != null) {
      return Future<Either<KanbanFailure, Board>>.syncValue(Left(colorFailure));
    }

    return _repository.createBoard(
      ownerId: ownerId,
      title: boardTitle,
      color: boardColor,
    );
  }

  /// Validates [title], then [IKanbanRepository.renameBoard].
  ///
  /// [ValueFailure.empty] is [KanbanFailure.emptyTitle].
  /// [ValueFailure.exceedingLength] is [KanbanFailure.titleTooLong].
  /// Either failure returns without calling the repository. Color,
  /// `owner_id`, and `created_at` stay on the stored board.
  Future<Either<KanbanFailure, Unit>> renameBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required String title,
  }) {
    final boardTitle = BoardTitle(title);
    final titleFailure = failureForTitle(boardTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(Left(titleFailure));
    }

    return _repository.renameBoard(
      ownerId: ownerId,
      boardId: boardId,
      title: boardTitle,
    );
  }

  /// Validates [colorHex], then [IKanbanRepository.updateBoardColor].
  ///
  /// [ValueFailure.invalidValue] is [KanbanFailure.invalidColor].
  /// Failures return without calling the repository. Title, `owner_id`,
  /// and `created_at` stay on the stored board.
  Future<Either<KanbanFailure, Unit>> updateBoardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required String colorHex,
  }) {
    final boardColor = BoardColor(colorHex);
    final colorFailure = failureForColor(boardColor.value);
    if (colorFailure != null) {
      return Future<Either<KanbanFailure, Unit>>.syncValue(Left(colorFailure));
    }

    return _repository.updateBoardColor(
      ownerId: ownerId,
      boardId: boardId,
      color: boardColor,
    );
  }

  /// Forwards [IKanbanRepository.reorderBoards].
  ///
  /// [targetIndex] is the insertion index among the other boards.
  Future<Either<KanbanFailure, Unit>> reorderBoards({
    required UniqueId ownerId,
    required UniqueId boardId,
    required int targetIndex,
  }) {
    return _repository.reorderBoards(
      ownerId: ownerId,
      boardId: boardId,
      targetIndex: targetIndex,
    );
  }

  /// Forwards [IKanbanRepository.deleteBoard].
  Future<Either<KanbanFailure, Unit>> deleteBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) {
    return _repository.deleteBoard(ownerId: ownerId, boardId: boardId);
  }
}
