import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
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
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
  });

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
    final authService = _MockAuthService();
    when(() => authService.sessionChanges)
        .thenAnswer((_) => const Stream<SessionChange>.empty());
    final boardsService = _MockBoardsService();
    final boardDetailService = _MockBoardDetailService();
    final todayBoardService = _MockTodayBoardService();
    final backupService = _MockBackupService();
    final preferencesService = _MockUserPreferencesService();
    _stubKanban(boardsService, boardDetailService, todayBoardService);
    _stubBackup(backupService, preferencesService);
    final authBloc = AuthBloc(authService);
    blocs.add(authBloc);
    if (state != const AuthState.unknown()) {
      authBloc.emit(state);
    }
    final router = createAppRouter(authBloc, initialLocation: requested);
    routers.add(router);

    await tester.pumpWidget(
      _routerApp(
        authService: authService,
        boardsService: boardsService,
        boardDetailService: boardDetailService,
        todayBoardService: todayBoardService,
        backupService: backupService,
        preferencesService: preferencesService,
        authBloc: authBloc,
        router: router,
      ),
    );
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
        requested: '/boards/today',
        settled: '/login',
        page: LoginPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/settings',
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
        state: AuthState.authenticated(_sessionUser),
        requested: '/login',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/register',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/splash',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards/123e4567-e89b-42d3-a456-426614174000',
        settled: '/boards/123e4567-e89b-42d3-a456-426614174000',
        page: BoardDetailPage,
        boardId: '123e4567-e89b-42d3-a456-426614174000',
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/settings',
        settled: '/settings',
        page: SettingsPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards/today',
        settled: '/boards/today',
        page: TodayBoardPage,
      );
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards/today/',
        settled: '/boards/today',
        page: TodayBoardPage,
      );
    });

    testWidgets('authenticated malformed boardId redirects to /boards', (
      tester,
    ) async {
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards/board-1',
        settled: '/boards',
        page: BoardsPage,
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
        state: AuthState.authenticated(_sessionUser),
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

    testWidgets('завершающий слэш канонизируется до редиректа', (tester) async {
      await show(
        tester,
        state: AuthState.authenticated(_sessionUser),
        requested: '/boards/',
        settled: '/boards',
        page: BoardsPage,
      );
      await show(
        tester,
        state: const AuthState.unauthenticated(),
        requested: '/login/',
        settled: '/login',
        page: LoginPage,
      );
    });

    testWidgets('реактивный редирект при смене состояния AuthBloc', (
      tester,
    ) async {
      final authService = _MockAuthService();
      when(() => authService.sessionChanges)
          .thenAnswer((_) => const Stream<SessionChange>.empty());
      final boardsService = _MockBoardsService();
      final boardDetailService = _MockBoardDetailService();
      final todayBoardService = _MockTodayBoardService();
      final backupService = _MockBackupService();
      final preferencesService = _MockUserPreferencesService();
      _stubKanban(boardsService, boardDetailService, todayBoardService);
      _stubBackup(backupService, preferencesService);
      final authBloc = AuthBloc(authService);
      blocs.add(authBloc);
      final router = createAppRouter(authBloc);
      routers.add(router);

      await tester.pumpWidget(
        _routerApp(
          authService: authService,
          boardsService: boardsService,
          boardDetailService: boardDetailService,
          todayBoardService: todayBoardService,
          backupService: backupService,
          preferencesService: preferencesService,
          authBloc: authBloc,
          router: router,
        ),
      );
      await tester.pump();
      expect(find.byType(SplashPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(SplashPage))).uri.path,
        '/splash',
      );

      authBloc.emit(AuthState.authenticated(_sessionUser));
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

const _sessionUserId = '550e8400-e29b-41d4-a716-446655440000';

final _sessionUser = User(
  id: const UniqueId.fromTrustedString(_sessionUserId),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 5, 9),
);

final class _MockAuthService extends Mock implements AuthService;

final class _MockBoardsService extends Mock implements BoardsService;

final class _MockBoardDetailService extends Mock implements BoardDetailService;

final class _MockTodayBoardService extends Mock implements TodayBoardService;

final class _MockBackupService extends Mock implements BackupService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;

final class _MockDirectoryPicker extends Mock implements IDirectoryPicker;

final class _MockBackupFilePicker extends Mock implements IBackupFilePicker;

final class _MockUrlLauncher extends Mock implements IExternalUrlLauncher;

void _stubBackup(BackupService backup, UserPreferencesService preferences) {
  when(() => backup.statusStream)
      .thenAnswer((_) => const Stream<BackupRunStatus>.empty());
  when(() => backup.currentStatus).thenReturn(const BackupRunStatus.idle());
  when(() => backup.isRunning).thenReturn(false);
  when(() => backup.isRestoring).thenReturn(false);
  when(() => backup.loadSettings())
      .thenAnswer((_) async => const Right(BackupSettings.defaults));
  when(() => preferences.watchPreferences(any())).thenAnswer(
    (_) => Stream.value(const Right(UserPreferences(showTodayBoard: true))),
  );
}

void _stubKanban(
  BoardsService boards,
  BoardDetailService detail,
  TodayBoardService today,
) {
  when(
    () => boards.watchBoards(any()),
  ).thenAnswer((_) => const Stream<Either<KanbanFailure, List<Board>>>.empty());
  when(
    () => detail.watchBoard(
      ownerId: any(named: 'ownerId'),
      boardId: any(named: 'boardId'),
    ),
  ).thenAnswer((_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty());
  when(
    () => today.watchTodayBoard(any()),
  ).thenAnswer((_) => const Stream<Either<KanbanFailure, TodayBoard>>.empty());
}

Widget _routerApp({
  required AuthService authService,
  required BoardsService boardsService,
  required BoardDetailService boardDetailService,
  required TodayBoardService todayBoardService,
  required BackupService backupService,
  required UserPreferencesService preferencesService,
  required AuthBloc authBloc,
  required GoRouter router,
}) {
  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AuthService>.value(value: authService),
      RepositoryProvider<BoardsService>.value(value: boardsService),
      RepositoryProvider<BoardDetailService>.value(value: boardDetailService),
      RepositoryProvider<TodayBoardService>.value(value: todayBoardService),
      RepositoryProvider<BackupService>.value(value: backupService),
      RepositoryProvider<UserPreferencesService>.value(
        value: preferencesService,
      ),
      RepositoryProvider<IDirectoryPicker>.value(value: _MockDirectoryPicker()),
      RepositoryProvider<IBackupFilePicker>.value(
        value: _MockBackupFilePicker(),
      ),
      RepositoryProvider<IExternalUrlLauncher>.value(value: _MockUrlLauncher()),
    ],
    child: BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}
