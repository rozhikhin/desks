import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:fpdart/fpdart.dart';

/// Maps a validated board, column, or card title's failure to [KanbanFailure].
KanbanFailure? failureForTitle(Either<ValueFailure, String> value) {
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

/// Maps a validated card description's failure to [KanbanFailure].
KanbanFailure? failureForDescription(Either<ValueFailure, String> value) {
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

/// Maps a validated palette color's failure to [KanbanFailure].
KanbanFailure? failureForColor(Either<ValueFailure, String> value) {
  return value.match((failure) {
    return switch (failure) {
      InvalidValue() => const KanbanFailure.invalidColor(),
      EmptyValue() ||
      ExceedingLength() ||
      InvalidUniqueId() ||
      TooShort() ||
      InvalidFormat() => throw UnexpectedValueError<String>(failure),
    };
  }, (_) => null);
}

/// Maps a validated checklist item title's failure to [KanbanFailure].
KanbanFailure? failureForChecklistItemTitle(
  Either<ValueFailure, String> value,
) {
  return value.match((failure) {
    return switch (failure) {
      EmptyValue() => const KanbanFailure.emptyChecklistItemTitle(),
      ExceedingLength() => const KanbanFailure.checklistItemTitleTooLong(),
      InvalidUniqueId() ||
      TooShort() ||
      InvalidFormat() ||
      InvalidValue() => throw UnexpectedValueError<String>(failure),
    };
  }, (_) => null);
}
