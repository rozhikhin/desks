import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/failure.dart';

part 'kanban_failure.freezed.dart';

/// Why a kanban operation failed.
///
/// The eight variants are the union of the failure tables in
/// `openspec/specs/kanban/boards.md`, `lists.md`, and `cards.md`.
@freezed
sealed class KanbanFailure with _$KanbanFailure implements Failure {
  const new _();

  const factory emptyTitle() = EmptyTitle;

  const factory titleTooLong() = TitleTooLong;

  const factory descriptionTooLong() = DescriptionTooLong;

  const factory invalidColor() = InvalidColor;

  const factory boardNotFound() = BoardNotFound;

  const factory listNotFound() = ListNotFound;

  const factory cardNotFound() = CardNotFound;

  const factory databaseFailure() = DatabaseFailure;
}
