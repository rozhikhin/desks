import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

/// Column name after `trim()`, from 1 to [maxLength] UTF-16 code units.
///
/// [value] is [Right] of the trimmed name. An empty trimmed name is
/// [ValueFailure.empty]; a longer one is [ValueFailure.exceedingLength].
/// [ValueFailure.failedValue] is the original input.
final class ListTitle extends ValueObject<String> {
  /// Validates [input] with `trim()` and `String.length`.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return ListTitle._(Left(ValueFailure.empty(failedValue: input)));
    }
    if (trimmed.length > maxLength) {
      return ListTitle._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }

    return ListTitle._(Right(trimmed));
  }

  /// Wraps [value] already read from SQLite, without checking it again.
  factory fromTrustedString(String value) => ListTitle._(Right(value));

  const new _(this.value);

  /// Inclusive upper bound (`String.length`).
  static const maxLength = 100;

  @override
  final Either<ValueFailure, String> value;
}
