import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

/// Holds the session gate the router redirects on.
///
/// Starts at [AuthState.unknown]. Profile data is not part of this step.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// Initial state is [AuthState.unknown].
  new() : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
  }

  void _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    if (state is AuthUnknown && event == const AuthEvent.started()) {
      return;
    }
    emit(const AuthState.unknown());
  }
}
