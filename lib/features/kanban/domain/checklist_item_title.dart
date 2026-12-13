import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

/// Checklist item title after `trim()`, from 1 to [maxLength] UTF-16 code
/// units.
///
/// [value] is [Right] of the trimmed title. An empty trimmed title is
/// [ValueFailure.empty]; a longer one is [ValueFailure.exceedingLength].
/// [ValueFailure.failedValue] is the original input.
final class ChecklistItemTitle extends ValueObject<String> {
  /// Validates [input] with `trim()` and `String.length`.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return ChecklistItemTitle._(Left(ValueFailure.empty(failedValue: input)));
    }
    if (trimmed.length > maxLength) {
      return ChecklistItemTitle._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }

    return ChecklistItemTitle._(Right(trimmed));
  }

  /// Wraps [value] already read from SQLite, without checking it again.
  factory fromTrustedString(String value) => ChecklistItemTitle._(Right(value));

  const new _(this.value);

  /// Inclusive upper bound (`String.length`).
  static const maxLength = 200;

  @override
  final Either<ValueFailure, String> value;
}
