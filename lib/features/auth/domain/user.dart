import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';

part 'user.freezed.dart';

/// Local account.
///
/// [createdAt] is UTC. The password hash stays in storage and is not a
/// field of this entity.
@freezed
sealed class User with _$User {
  const factory({
    required UniqueId id,
    required EmailAddress email,
    required DateTime createdAt,
  }) = _User;
}
