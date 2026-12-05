import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_event.freezed.dart';

/// Inputs for the session bloc.
///
/// Sign-in, registration, and logout events arrive with the auth screens.
@freezed
sealed class AuthEvent with _$AuthEvent {
  /// Placeholder until the session check is wired.
  const factory started() = AuthStarted;
}
