import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/i_kanban_repository.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';

/// Open-board reads and creation of columns and cards.
///
/// Not `final`: presentation tests implement it with mocktail.
/// Rename, delete, reorder, and move stay out of this task.
class BoardDetailService {
  /// The only collaborator is [IKanbanRepository].
  new(this._repository);

  final IKanbanRepository _repository;

  /// Forwards [IKanbanRepository.watchBoard].
  Stream<Either<KanbanFailure, BoardDetail>> watchBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) {
    return _repository.watchBoard(ownerId: ownerId, boardId: boardId);
  }

  /// Validates [title], then [IKanbanRepository.createList].
  ///
  /// [ValueFailure.empty] is [KanbanFailure.emptyTitle].
  /// [ValueFailure.exceedingLength] is [KanbanFailure.titleTooLong].
  /// Either failure returns without calling the repository.
  Future<Either<KanbanFailure, BoardList>> createList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required String title,
  }) {
    final listTitle = ListTitle(title);
    final titleFailure = _failureForTitle(listTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, BoardList>>.syncValue(
        Left(titleFailure),
      );
    }

    return _repository.createList(
      ownerId: ownerId,
      boardId: boardId,
      title: listTitle,
    );
  }

  /// Validates [title], then [description], then
  /// [IKanbanRepository.createCard].
  ///
  /// Title failures win over a description that is also too long.
  /// [ValueFailure.exceedingLength] on the description is
  /// [KanbanFailure.descriptionTooLong]. Validation failures return
  /// without calling the repository.
  Future<Either<KanbanFailure, KanbanCard>> createCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required String title,
    required String description,
  }) {
    final cardTitle = CardTitle(title);
    final titleFailure = _failureForTitle(cardTitle.value);
    if (titleFailure != null) {
      return Future<Either<KanbanFailure, KanbanCard>>.syncValue(
        Left(titleFailure),
      );
    }

    final cardDescription = CardDescription(description);
    final descriptionFailure = _failureForDescription(cardDescription.value);
    if (descriptionFailure != null) {
      return Future<Either<KanbanFailure, KanbanCard>>.syncValue(
        Left(descriptionFailure),
      );
    }

    return _repository.createCard(
      ownerId: ownerId,
      boardId: boardId,
      listId: listId,
      title: cardTitle,
      description: cardDescription,
    );
  }
}

KanbanFailure? _failureForTitle(Either<ValueFailure, String> value) {
  return value.match((failure) {
    return switch (failure) {
      EmptyValue() => const KanbanFailure.emptyTitle(),
      ExceedingLength() => const KanbanFailure.titleTooLong(),
      InvalidUniqueId() ||
      TooShort() ||
      InvalidFormat() ||
      InvalidValue() => throw UnexpectedValueError<String>(failure),
    };
  }, (_) => null);
}

KanbanFailure? _failureForDescription(Either<ValueFailure, String> value) {
  return value.match((failure) {
    return switch (failure) {
      ExceedingLength() => const KanbanFailure.descriptionTooLong(),
      EmptyValue() ||
      InvalidUniqueId() ||
      TooShort() ||
      InvalidFormat() ||
      InvalidValue() => throw UnexpectedValueError<String>(failure),
    };
  }, (_) => null);
}
