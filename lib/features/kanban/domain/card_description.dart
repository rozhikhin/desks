import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

/// Card description after `trim()`, from 0 to [maxLength] code units.
///
/// Edge whitespace, including newlines, is removed. Line breaks inside
/// the text stay. An empty result is valid. [ValueFailure.failedValue]
/// on [ValueFailure.exceedingLength] is the original input.
final class CardDescription extends ValueObject<String> {
  /// Validates [input] with `trim()` and `String.length`.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.length > maxLength) {
      return CardDescription._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }

    return CardDescription._(Right(trimmed));
  }

  /// Wraps [value] already read from SQLite, without checking it again.
  factory fromTrustedString(String value) => CardDescription._(Right(value));

  const new _(this.value);

  /// Inclusive upper bound (`String.length`). Empty text is allowed.
  static const maxLength = 2000;

  @override
  final Either<ValueFailure, String> value;
}
