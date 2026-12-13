import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

/// Validated absolute file path to a SQLite backup file on Linux.
final class BackupFilePath extends ValueObject<String> {
  /// Trims [input] and validates that it is a non-empty absolute path
  /// within [maxLength] characters and without NUL bytes.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return BackupFilePath._(Left(ValueFailure.empty(failedValue: input)));
    }
    if (trimmed.length > maxLength) {
      return BackupFilePath._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }
    if (!trimmed.startsWith('/') || trimmed.contains('\u0000')) {
      return BackupFilePath._(
        Left(ValueFailure.invalidFormat(failedValue: input)),
      );
    }
    return BackupFilePath._(Right(trimmed));
  }

  /// Wraps a path already verified elsewhere.
  factory fromTrustedString(String value) => BackupFilePath._(Right(value));

  const new _(this.value);

  /// Standard Linux `PATH_MAX` upper bound.
  static const int maxLength = 4096;

  @override
  final Either<ValueFailure, String> value;
}
