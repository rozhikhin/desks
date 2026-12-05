import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

/// Strictly positive finite order key (`isFinite && > 0`).
///
/// `0.0`, `-0.0`, negatives, `NaN`, and infinities are
/// [ValueFailure.invalidValue]. The check is O(1), so
/// [Position.fromTrustedDouble] uses the same rule and cannot store an
/// invalid [Right].
final class Position extends ValueObject<double> {
  /// Accepts [input] only when `input.isFinite && input > 0`.
  factory(double input) {
    if (input.isFinite && input > 0) {
      return Position._(Right(input));
    }

    return Position._(Left(ValueFailure.invalidValue(failedValue: input)));
  }

  /// Same check as [Position.new]. Kept for SQLite reads.
  factory fromTrustedDouble(double value) => Position(value);

  const new _(this.value);

  @override
  final Either<ValueFailure, double> value;
}
