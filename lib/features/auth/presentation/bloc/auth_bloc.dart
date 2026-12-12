import 'dart:async';

import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Session gate the router redirects on.
///
/// Subscribes to [AuthService.sessionChanges] in the constructor and does not
/// read storage until `main` adds [AuthEvent.started].
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// The only collaborator is [AuthService].
  new(this._authService) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignedIn>(_onSignedIn);
    on<AuthSignedOut>(_onSignedOut);
    on<AuthRegistrationSessionFailed>(_onRegistrationSessionFailed);
    on<AuthFailureCleared>(_onFailureCleared);
    on<AuthLogoutRequested>(_onLogoutRequested);
    _sessionSubscription = _authService.sessionChanges.listen((change) {
      if (isClosed) {
        return;
      }
      switch (change) {
        case SessionAuthenticated(:final user):
          add(AuthEvent.signedIn(user));
        case SessionUnauthenticated():
          add(const AuthEvent.signedOut());
        case SessionRegistrationPersistenceFailed():
          add(const AuthEvent.registrationSessionFailed());
      }
    });
  }

  final AuthService _authService;
  late final StreamSubscription<SessionChange> _sessionSubscription;
  var _logoutInFlight = false;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    if (state is! AuthUnknown) {
      return;
    }
    final result = await _authService.getCurrentUser();
    if (emit.isDone || state is! AuthUnknown) {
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

  void _onSignedOut(AuthSignedOut event, Emitter<AuthState> emit) {
    emit(const AuthState.unauthenticated());
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    await super.close();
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
        (failure) {
          final latest = state;
          if (latest is AuthAuthenticated && latest.user == user) {
            emit(AuthState.authenticated(user, failure: failure));
          }
        },
        (_) {
          // Successful logout publishes SessionChange.unauthenticated() on
          // AuthService.sessionChanges, so AuthSignedOut owns the transition.
        },
      );
    } finally {
      _logoutInFlight = false;
    }
  }
}
