import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/router/app_router.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

void main() {
  final blocs = <AuthBloc>[];
  final routers = <GoRouter>[];

  tearDown(() async {
    for (final router in routers) {
      router.dispose();
    }
    routers.clear();
    for (final bloc in blocs) {
      await bloc.close();
    }
    blocs.clear();
  });

  Future<void> show(
    WidgetTester tester, {
    required AuthState state,
    required String requested,
    required String settled,
    required Type page,
    String? boardId,
  }) async {
    final authBloc = AuthBloc();
    blocs.add(authBloc);
    if (state != const AuthState.unknown()) {
      authBloc.emit(state);
    }
    final router = createAppRouter(authBloc, initialLocation: requested);
    routers.add(router);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(find.byType(page), findsOneWidget);
    final context = tester.element(find.byType(page));
    expect(GoRouterState.of(context).uri.path, settled);
    if (boardId != null) {
      expect(
        tester.widget<BoardDetailPage>(find.byType(BoardDetailPage)).boardId,
        boardId,
      );
    }
  }

  group('openspec/specs/auth/spec.md — Requirement: Редиректы', () {
    testWidgets('Scenario: Защищённый маршрут без сессии', (tester) async {
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/boards',
        settled: '/login',
        page: LoginPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/boards/board-1',
        settled: '/login',
        page: LoginPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/login',
        settled: '/login',
        page: LoginPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/register',
        settled: '/register',
        page: RegisterPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/splash',
        settled: '/login',
        page: LoginPage,
      );
    });

    testWidgets('Scenario: Гостевой маршрут с сессией', (tester) async {
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/login',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/register',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/splash',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/boards',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/boards/board-1',
        settled: '/boards/board-1',
        page: BoardDetailPage,
        boardId: 'board-1',
      );
    });

    testWidgets('Scenario: Проверка ещё не закончилась', (tester) async {
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/splash',
        settled: '/splash',
        page: SplashPage,
      );
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/login',
        settled: '/splash',
        page: SplashPage,
      );
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/boards',
        settled: '/splash',
        page: SplashPage,
      );
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/boards/board-1',
        settled: '/splash',
        page: SplashPage,
      );
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/missing',
        settled: '/splash',
        page: SplashPage,
      );
    });

    testWidgets('Scenario: Неизвестный маршрут', (tester) async {
      await show(
        tester,
        state: const AuthState.authenticated(),
        requested: '/does-not-exist',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/does-not-exist',
        settled: '/login',
        page: LoginPage,
      );
      await show(
        tester,
        state: const AuthState.unknown(),
        requested: '/does-not-exist',
        settled: '/splash',
        page: SplashPage,
      );
    });

    testWidgets('реактивный редирект при смене состояния AuthBloc', (
      tester,
    ) async {
      final authBloc = AuthBloc();
      blocs.add(authBloc);
      final router = createAppRouter(authBloc);
      routers.add(router);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      expect(find.byType(SplashPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(SplashPage))).uri.path,
        '/splash',
      );

      authBloc.emit(const AuthState.authenticated());
      await tester.pump();
      await tester.pump();
      expect(find.byType(BoardsPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(BoardsPage))).uri.path,
        '/boards',
      );

      authBloc.emit(const AuthState.unauthenticated());
      await tester.pump();
      await tester.pump();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(LoginPage))).uri.path,
        '/login',
      );

      authBloc.emit(const AuthState.unknown());
      await tester.pump();
      await tester.pump();
      expect(find.byType(SplashPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(SplashPage))).uri.path,
        '/splash',
      );
    });
  });
}
