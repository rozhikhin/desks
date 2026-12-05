import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

/// Session gate the router redirects on.
///
/// Does not read the session in the constructor. `main` adds
/// [AuthEvent.started] after dependencies are registered.
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// The only collaborator is [AuthService].
  new(this._authService) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignedIn>(_onSignedIn);
    on<AuthRegistrationSessionFailed>(_onRegistrationSessionFailed);
    on<AuthFailureCleared>(_onFailureCleared);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final AuthService _authService;
  var _logoutInFlight = false;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final result = await _authService.getCurrentUser();
    if (emit.isDone) {
      return;
    }
    result.match(
      (failure) => emit(AuthState.unauthenticated(failure: failure)),
      (option) {
        final user = option.toNullable();
        if (user == null) {
          emit(const AuthState.unauthenticated());
          return;
        }
        emit(AuthState.authenticated(user));
      },
    );
  }

  void _onSignedIn(AuthSignedIn event, Emitter<AuthState> emit) {
    emit(AuthState.authenticated(event.user));
  }

  void _onRegistrationSessionFailed(
    AuthRegistrationSessionFailed event,
    Emitter<AuthState> emit,
  ) {
    emit(
      const AuthState.unauthenticated(
        failure: AuthFailure.registrationSessionFailure(),
      ),
    );
  }

  void _onFailureCleared(AuthFailureCleared event, Emitter<AuthState> emit) {
    switch (state) {
      case AuthUnauthenticated(:final failure) when failure != null:
        emit(const AuthState.unauthenticated());
      case final AuthAuthenticated authenticated
          when authenticated.failure != null:
        emit(authenticated.copyWith(failure: null));
      case _:
        return;
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Ignore a second request until logout() finishes. droppable() is not
    // used because it never completes Bloc.close().
    if (_logoutInFlight) {
      return;
    }
    final current = state;
    if (current is! AuthAuthenticated || current.isLoggingOut) {
      return;
    }
    final user = current.user;
    _logoutInFlight = true;
    emit(AuthState.authenticated(user, isLoggingOut: true));
    try {
      final result = await _authService.logout();
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(AuthState.authenticated(user, failure: failure)),
        (_) => emit(const AuthState.unauthenticated()),
      );
    } finally {
      _logoutInFlight = false;
    }
  }
}
