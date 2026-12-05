import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

/// Card name after `trim()`, from 1 to [maxLength] UTF-16 code units.
///
/// [value] is [Right] of the trimmed name. An empty trimmed name is
/// [ValueFailure.empty]; a longer one is [ValueFailure.exceedingLength].
/// [ValueFailure.failedValue] is the original input.
final class CardTitle extends ValueObject<String> {
  /// Validates [input] with `trim()` and `String.length`.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return CardTitle._(Left(ValueFailure.empty(failedValue: input)));
    }
    if (trimmed.length > maxLength) {
      return CardTitle._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }

    return CardTitle._(Right(trimmed));
  }

  /// Wraps [value] already read from SQLite, without checking it again.
  factory fromTrustedString(String value) => CardTitle._(Right(value));

  const new _(this.value);

  /// Inclusive upper bound (`String.length`).
  static const maxLength = 100;

  @override
  final Either<ValueFailure, String> value;
}
