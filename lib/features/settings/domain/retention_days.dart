import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

final RegExp _digitsOnly = RegExp(r'^\d+$');

/// Number of days to retain backups (`1..3650`, default `30`).
final class RetentionDays extends ValueObject<int> {
  /// Validates [input] against `[minDays, maxDays]`.
  factory(int input) {
    if (input < minDays || input > maxDays) {
      return RetentionDays._(
        Left(ValueFailure.invalidValue(failedValue: input)),
      );
    }
    return RetentionDays._(Right(input));
  }

  /// Parses decimal integer user input after `trim()`.
  factory fromInput(String raw) {
    final trimmed = raw.trim();
    if (!_digitsOnly.hasMatch(trimmed)) {
      return RetentionDays._(Left(ValueFailure.invalidValue(failedValue: raw)));
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < minDays || parsed > maxDays) {
      return RetentionDays._(Left(ValueFailure.invalidValue(failedValue: raw)));
    }
    return RetentionDays._(Right(parsed));
  }

  /// Wraps a trusted integer read from SQLite.
  factory fromTrustedInt(int value) => RetentionDays._(Right(value));

  const new _(this.value);

  /// Minimum allowed retention window in days.
  static const int minDays = 1;

  /// Maximum allowed retention window in days (10 years).
  static const int maxDays = 3650;

  /// Default retention period specified by OpenSpec.
  static const int defaultDays = 30;

  @override
  final Either<ValueFailure, int> value;
}
