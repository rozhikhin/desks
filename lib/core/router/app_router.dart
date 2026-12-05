import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

/// Builds the router bound to [authBloc].
///
/// Redirects follow `openspec/specs/auth/spec.md` (Requirement: Редиректы).
/// [initialLocation] defaults to `/splash`.
GoRouter createAppRouter(
  AuthBloc authBloc, {
  String initialLocation = '/splash',
}) {
  final refresh = _AuthRouterRefresh(authBloc);
  return GoRouter(
    initialLocation: initialLocation,
    overridePlatformDefaultLocation: true,
    refreshListenable: refresh,
    redirect: (_, state) {
      return _redirectFor(authBloc.state, state.uri.path);
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/boards', builder: (_, _) => const BoardsPage()),
      GoRoute(
        path: '/boards/:boardId',
        builder: (_, state) {
          return BoardDetailPage(boardId: state.pathParameters['boardId']!);
        },
      ),
    ],
  );
}

const Set<String> _guestPaths = {'/login', '/register'};

String? _redirectFor(AuthState authState, String path) {
  final location = _canonicalPath(path);
  return switch (authState) {
    AuthUnknown() => location == '/splash' ? null : '/splash',
    AuthUnauthenticated() => _guestPaths.contains(location) ? null : '/login',
    AuthAuthenticated() => _isBoardLocation(location) ? null : '/boards',
  };
}

String _canonicalPath(String path) {
  if (path.length > 1 && path.endsWith('/')) {
    return path.substring(0, path.length - 1);
  }
  return path;
}

bool _isBoardLocation(String location) {
  if (location == '/boards') {
    return true;
  }
  final segments = Uri.parse(location).pathSegments;
  return segments.length == 2 &&
      segments.first == 'boards' &&
      segments.last.isNotEmpty;
}

/// Forwards [AuthBloc] emissions to a [GoRouter] refresh listenable.
///
/// [GoRouter] removes the listener on dispose and does not dispose the
/// listenable, so the last [removeListener] releases the subscription.
final class _AuthRouterRefresh extends ChangeNotifier {
  new(AuthBloc authBloc) {
    _subscription = authBloc.stream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;
  bool _released = false;

  void _release() {
    if (_released) {
      return;
    }
    _released = true;
    unawaited(_subscription.cancel());
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _release();
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }
}

/// Session check placeholder.
class SplashPage extends StatelessWidget {
  /// Waiting screen for [AuthState.unknown].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

/// Sign-in placeholder.
class LoginPage extends StatelessWidget {
  /// Guest screen. The form arrives with the auth feature.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.shrink());
  }
}

/// Registration placeholder.
class RegisterPage extends StatelessWidget {
  /// Guest screen. The form arrives with the auth feature.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.shrink());
  }
}

/// Board list placeholder.
class BoardsPage extends StatelessWidget {
  /// Protected screen for an authenticated session.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.shrink());
  }
}

/// Open-board placeholder.
class BoardDetailPage extends StatelessWidget {
  /// [boardId] is the path segment of `/boards/:boardId`.
  const new({required this.boardId, super.key});

  /// Identifier from the route.
  final String boardId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Text(boardId));
  }
}
