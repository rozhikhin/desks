import 'package:freezed_annotation/freezed_annotation.dart';

part 'value_failure.freezed.dart';

/// Why a domain value was rejected.
///
/// String length is `String.length` (UTF-16 code units).
@freezed
sealed class ValueFailure with _$ValueFailure {
  /// [failedValue] is not a UUID accepted by `Uuid.isValidUUID`.
  const factory invalidUniqueId({required String failedValue}) =
      InvalidUniqueId;

  /// [failedValue] is empty.
  const factory empty({required String failedValue}) = EmptyValue;

  /// [failedValue] is shorter than [minLength].
  const factory tooShort({
    required String failedValue,
    required int minLength,
  }) = TooShort;

  /// [failedValue] is longer than [maxLength].
  const factory exceedingLength({
    required String failedValue,
    required int maxLength,
  }) = ExceedingLength;

  /// [failedValue] does not match the expected format.
  const factory invalidFormat({required String failedValue}) = InvalidFormat;

  /// [failedValue] breaks an invariant other than string length or format.
  const factory invalidValue({required Object failedValue}) = InvalidValue;
}
