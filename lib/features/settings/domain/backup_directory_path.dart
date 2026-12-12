import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

/// Validated absolute directory path for storing database backups on Linux.
final class BackupDirectoryPath extends ValueObject<String> {
  /// Trims [input] and validates that it is a non-empty absolute path
  /// within [maxLength] characters and without NUL bytes.
  factory(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return BackupDirectoryPath._(
        Left(ValueFailure.empty(failedValue: input)),
      );
    }
    if (trimmed.length > maxLength) {
      return BackupDirectoryPath._(
        Left(
          ValueFailure.exceedingLength(
            failedValue: input,
            maxLength: maxLength,
          ),
        ),
      );
    }
    if (!trimmed.startsWith('/') || trimmed.contains('\u0000')) {
      return BackupDirectoryPath._(
        Left(ValueFailure.invalidFormat(failedValue: input)),
      );
    }
    return BackupDirectoryPath._(Right(trimmed));
  }

  /// Wraps a path already verified elsewhere.
  factory fromTrustedString(String value) =>
      BackupDirectoryPath._(Right(value));

  const new _(this.value);

  /// Standard Linux `PATH_MAX` upper bound.
  static const int maxLength = 4096;

  @override
  final Either<ValueFailure, String> value;
}
