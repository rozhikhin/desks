import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;
import 'package:trello_clone/core/domain/value_failure.dart';

/// Immutable domain value validated into [Either].
@immutable
abstract class ValueObject<T> {
  const new();

  /// [Right] holds a valid [T]. [Left] holds why validation failed.
  Either<ValueFailure, T> get value;

  /// Whether [value] is [Right].
  bool isValid() => value.isRight();

  /// Valid [T], or throws [UnexpectedValueError] when [value] is [Left].
  T getOrCrash() =>
      value.getOrElse((failure) => throw UnexpectedValueError<T>(failure));

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is ValueObject<T> &&
        other.runtimeType == runtimeType &&
        other.value == value;
  }

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => 'ValueObject($value)';
}

/// Thrown when [ValueObject.getOrCrash] is called on an invalid value.
final class UnexpectedValueError<T> extends Error {
  new(this.valueFailure);

  final ValueFailure valueFailure;

  @override
  String toString() => 'UnexpectedValueError($valueFailure)';
}
