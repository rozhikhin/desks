import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/domain/user.dart';

part 'auth_state.freezed.dart';

/// Session gate for the router.
///
/// [AuthFailure] on `unauthenticated` is a transient message (startup or
/// partial registration). [AuthFailure] on `authenticated` is a failed logout.
@freezed
sealed class AuthState with _$AuthState {
  /// Session check has not finished.
  const factory unknown() = AuthUnknown;

  /// A session is present.
  ///
  /// [isLoggingOut] blocks «Выйти». [failure] is null while logout runs, so a
  /// later [AuthFailure.storageFailure] is a new state and reaches the UI.
  const factory authenticated(
    User user, {
    @Default(false) bool isLoggingOut,
    AuthFailure? failure,
  }) = AuthAuthenticated;

  /// No session is present.
  const factory unauthenticated({AuthFailure? failure}) = AuthUnauthenticated;
}
