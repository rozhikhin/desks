import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_state.freezed.dart';

/// Session gate for the router.
///
/// `User` and `AuthFailure` are added with the auth feature. This step only
/// distinguishes the three redirect modes.
@freezed
sealed class AuthState with _$AuthState {
  /// Session check has not finished.
  const factory unknown() = AuthUnknown;

  /// A session is present.
  const factory authenticated() = AuthAuthenticated;

  /// No session is present.
  const factory unauthenticated() = AuthUnauthenticated;
}
