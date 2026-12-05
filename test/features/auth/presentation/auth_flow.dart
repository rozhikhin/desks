import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/core/router/app_router.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/user.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';

/// A user equal to every other [sampleAuthUser] call.
User sampleAuthUser() {
  return User(
    id: const UniqueId.fromTrustedString(_userId),
    email: EmailAddress.fromTrustedString('user@example.com'),
    createdAt: DateTime.utc(2026, 12, 5, 9),
  );
}

/// Mocktail stand-in for [AuthService].
final class MockAuthService extends Mock implements AuthService;

/// Router plus the providers the auth pages read.
final class AuthFlow {
  /// [location] is the first route. [state] defaults to unauthenticated.
  /// Pass [AuthState.unknown] to stay on the session check.
  new({this.location = '/login', AuthState? state}) {
    service = MockAuthService();
    bloc = AuthBloc(service);
    final initial = state ?? const AuthState.unauthenticated();
    if (initial is! AuthUnknown) {
      bloc.emit(initial);
    }
    router = createAppRouter(bloc, initialLocation: location);
  }

  /// Requested path before redirects.
  final String location;

  /// Collaborator of the form cubits.
  late final MockAuthService service;

  /// Session gate bound to [router].
  late final AuthBloc bloc;

  /// App router under test.
  late final GoRouter router;

  /// Mounts the router under [AuthService] and [AuthBloc].
  Future<void> pump(WidgetTester tester) {
    return tester.pumpWidget(
      RepositoryProvider<AuthService>.value(
        value: service,
        child: BlocProvider<AuthBloc>.value(
          value: bloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
  }

  /// Releases the router and the bloc.
  Future<void> dispose() async {
    router.dispose();
    await bloc.close();
  }
}

/// [TextField] whose label is [label].
Finder fieldLabeled(String label) {
  return find.byWidgetPredicate((widget) {
    if (widget is! TextField) {
      return false;
    }
    final decoration = widget.decoration;
    return decoration is InputDecoration && decoration.labelText == label;
  });
}

/// Fails when any [TextField] sets `maxLength`.
void expectNoMaxLength(WidgetTester tester) {
  final fields = tester.widgetList<TextField>(find.byType(TextField));
  expect(fields, isNotEmpty);
  for (final field in fields) {
    expect(field.maxLength, isNull);
  }
}
