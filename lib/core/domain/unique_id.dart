import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';
import 'package:uuid/uuid.dart';

/// Client-generated entity identity (UUID string).
///
/// [UniqueId.new] generates a UUID v4.
/// [UniqueId.fromUniqueString] returns [Right] when `Uuid.isValidUUID`
/// accepts the input, and [Left] of [ValueFailure.invalidUniqueId]
/// otherwise.
/// [UniqueId.fromTrustedString] wraps an already checked id (such as a
/// value read from SQLite) and does not validate it again.
final class UniqueId extends ValueObject<String> {
  /// Generates a new UUID v4.
  factory() => UniqueId.fromTrustedString(const Uuid().v4());

  /// Wraps [input] without checking `Uuid.isValidUUID`.
  ///
  /// Use this for ids this client just generated or that were read from
  /// SQLite after they had already been stored as identifiers.
  const new fromTrustedString(String input) : _value = input;

  final String _value;

  /// Parses [input] with `Uuid.isValidUUID`.
  ///
  /// Returns a valid [UniqueId] on success. Returns [Left] with
  /// [ValueFailure.invalidUniqueId] when [input] is empty or not a UUID.
  static Either<ValueFailure, UniqueId> fromUniqueString(String input) {
    if (Uuid.isValidUUID(fromString: input)) {
      return Right(UniqueId.fromTrustedString(input));
    }

    return Left(ValueFailure.invalidUniqueId(failedValue: input));
  }

  @override
  Either<ValueFailure, String> get value => Right(_value);

  @override
  String toString() => 'UniqueId($value)';
}
