import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

/// Email stored only after `trim()` and `toLowerCase()`.
///
/// An empty normalized string, `String.length` above 254, or a string that
/// does not match `^[^@\s]+@[^@\s]+\.[^@\s]+$` in full is rejected.
final class EmailAddress extends ValueObject<String> {
  /// Validates [input] and keeps the normalized address when it is valid.
  ///
  /// [ValueFailure.failedValue] is the original [input], not the
  /// normalized string.
  factory(String input) {
    final normalized = input.trim().toLowerCase();
    if (normalized.isEmpty) {
      return EmailAddress._(Left(ValueFailure.empty(failedValue: input)));
    }
    if (normalized.length > 254) {
      return EmailAddress._(
        Left(ValueFailure.exceedingLength(failedValue: input, maxLength: 254)),
      );
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized)) {
      return EmailAddress._(
        Left(ValueFailure.invalidFormat(failedValue: input)),
      );
    }

    return EmailAddress._(Right(normalized));
  }

  /// Wraps [normalized] already read from SQLite, without checking it again.
  factory fromTrustedString(String normalized) =>
      EmailAddress._(Right(normalized));

  const new _(this.value);

  @override
  final Either<ValueFailure, String> value;
}
