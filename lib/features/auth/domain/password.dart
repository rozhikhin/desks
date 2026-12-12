import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

/// Password as typed, with no `trim()`.
///
/// Valid when `8 <= input.length <= 128`, counted with `String.length`.
/// Spaces, including a password made only of spaces, are kept.
final class Password extends ValueObject<String> {
  /// Validates [input] and stores it unchanged when it is valid.
  factory(String input) {
    if (input.length < 8) {
      return const Password._(
        Left(ValueFailure.tooShort(failedValue: '***', minLength: 8)),
      );
    }
    if (input.length > 128) {
      return const Password._(
        Left(ValueFailure.exceedingLength(failedValue: '***', maxLength: 128)),
      );
    }

    return Password._(Right(input));
  }

  const new _(this.value);

  @override
  final Either<ValueFailure, String> value;

  /// Does not include the password, so logs stay safe.
  @override
  String toString() => 'Password(***)';
}
