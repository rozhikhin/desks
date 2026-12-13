import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/router/app_router.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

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

/// Mocktail stand-in for [BoardsService].
final class MockBoardsService extends Mock implements BoardsService;

/// Mocktail stand-in for [BoardDetailService].
final class MockBoardDetailService extends Mock implements BoardDetailService;

/// Mocktail stand-in for [TodayBoardService].
final class MockTodayBoardService extends Mock implements TodayBoardService;

/// Mocktail stand-in for [UserPreferencesService].
final class MockUserPreferencesService extends Mock
    implements UserPreferencesService;

/// Router plus the providers the auth pages read.
final class AuthFlow {
  /// [location] is the first route. [state] defaults to unauthenticated.
  /// Pass [AuthState.unknown] to stay on the session check.
  new({this.location = '/login', AuthState? state}) {
    service = MockAuthService();
    sessionChanges = StreamController<SessionChange>.broadcast();
    when(() => service.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    boardsService = MockBoardsService();
    boardDetailService = MockBoardDetailService();
    todayBoardService = MockTodayBoardService();
    userPreferencesService = MockUserPreferencesService();
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
    when(() => boardsService.watchBoards(any())).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
    );
    when(
      () => boardDetailService.watchBoard(
        ownerId: any(named: 'ownerId'),
        boardId: any(named: 'boardId'),
      ),
    ).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
    );
    when(() => todayBoardService.watchTodayBoard(any())).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, TodayBoard>>.empty(),
    );
    when(() => userPreferencesService.watchPreferences(any()))
        .thenAnswer((_) => Stream.value(const Right(UserPreferences.defaults)));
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

  /// Broadcast controller backing [AuthService.sessionChanges].
  late final StreamController<SessionChange> sessionChanges;

  /// Board list collaborator. `watchBoards` stays empty in auth tests.
  late final MockBoardsService boardsService;

  /// Open-board collaborator. `watchBoard` stays empty in auth tests.
  late final MockBoardDetailService boardDetailService;

  /// Virtual Today board collaborator.
  late final MockTodayBoardService todayBoardService;

  /// Per-user preferences collaborator.
  late final MockUserPreferencesService userPreferencesService;

  /// Session gate bound to [router].
  late final AuthBloc bloc;

  /// App router under test.
  late final GoRouter router;

  /// Mounts the router under [AuthService] and [AuthBloc].
  Future<void> pump(WidgetTester tester) {
    return tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: service),
          RepositoryProvider<BoardsService>.value(value: boardsService),
          RepositoryProvider<BoardDetailService>.value(
            value: boardDetailService,
          ),
          RepositoryProvider<TodayBoardService>.value(value: todayBoardService),
          RepositoryProvider<UserPreferencesService>.value(
            value: userPreferencesService,
          ),
        ],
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
    await sessionChanges.close();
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
