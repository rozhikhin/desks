import 'package:desks/features/auth/domain/user.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_event.freezed.dart';

/// Inputs for the session bloc.
///
/// `started` is dispatched from `main`, not from the bloc constructor.
@freezed
sealed class AuthEvent with _$AuthEvent {
  /// Reads the saved session via `AuthService.getCurrentUser`.
  const factory started() = AuthStarted;

  /// Opens a session after login or registration returned [user].
  const factory signedIn(User user) = AuthSignedIn;

  /// Account row exists, but the session key was not stored.
  const factory registrationSessionFailed() = AuthRegistrationSessionFailed;

  /// Session ended via `AuthService.sessionChanges`.
  const factory signedOut() = AuthSignedOut;

  /// Asks to delete `current_user_id`.
  const factory logoutRequested() = AuthLogoutRequested;

  /// Drops a transient auth failure without changing the session.
  const factory failureCleared() = AuthFailureCleared;
}
