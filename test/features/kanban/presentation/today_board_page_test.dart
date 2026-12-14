import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/pages/today_board_page.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';
const _boardWorkId = '123e4567-e89b-42d3-a456-426614174010';
const _boardHomeId = '123e4567-e89b-42d3-a456-426614174011';
const _listWorkId = '223e4567-e89b-42d3-a456-426614174010';
const _listHomeId = '223e4567-e89b-42d3-a456-426614174011';
const _card1Id = '323e4567-e89b-42d3-a456-426614174010';
const _card2Id = '323e4567-e89b-42d3-a456-426614174011';

final _user = User(
  id: const UniqueId.fromTrustedString(_userId),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 13),
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
  });

  group('openspec/specs/kanban/boards.md — TodayBoardPage', () {
    testWidgets(
      'Scenario: Пустое состояние на /boards/today и кнопка К доскам',
      (tester) async {
        final harness = _TodayHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);

        // Loading spinner before first snapshot.
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await harness.showToday(tester, const TodayBoard(columns: []));

        final appBar = tester.widget<AppBar>(find.byType(AppBar));
        expect(appBar.backgroundColor, colorFromBoardHex('#B04632'));
        expect(find.text('Сегодня'), findsOneWidget);
        expect(find.byTooltip('Действия с доской'), findsNothing);
        expect(find.byKey(const Key('app_menu_button')), findsOneWidget);
        expect(find.text('На сегодня нет задач в работе'), findsOneWidget);
        expect(find.text('К доскам'), findsOneWidget);

        await tester.tap(find.text('К доскам'));
        await tester.pumpAndSettle();
        expect(find.text('boards_root'), findsOneWidget);
      },
    );

    testWidgets(
      'Scenario: Проекция задач «В работе» — колонки по доскам, цвета, '
      'отсутствие меню карточки и DnD, просмотр и переход к исходной доске',
      (tester) async {
        final harness = _TodayHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);

        final workBoard = _board(
          id: _boardWorkId,
          title: 'Работа',
          colorHex: '#0079BF',
          position: 1024,
        );
        final homeBoard = _board(
          id: _boardHomeId,
          title: 'Личное',
          colorHex: '#519839',
          position: 2048,
        );
        final card1 = _card(
          id: _card1Id,
          listId: _listWorkId,
          title: 'Отчёт',
          description: 'Подробное описание задачи для просмотра',
          colorHex: '#D29034',
        );
        final card2 = _card(
          id: _card2Id,
          listId: _listHomeId,
          title: 'Купить молоко',
          description: '',
        );

        await harness.showToday(
          tester,
          TodayBoard(
            columns: [
              TodayBoardColumn(board: workBoard, cards: [card1]),
              TodayBoardColumn(board: homeBoard, cards: [card2]),
            ],
          ),
        );

        expect(find.text('Работа'), findsOneWidget);
        expect(find.text('Личное'), findsOneWidget);
        expect(find.text('Отчёт'), findsOneWidget);
        expect(
          find.text('Подробное описание задачи для просмотра'),
          findsOneWidget,
        );
        expect(find.text('Купить молоко'), findsOneWidget);

        // Columns show source board color strip, colored card shows left strip.
        expect(find.byKey(columnColorStripKey(_boardWorkId)), findsOneWidget);
        expect(find.byKey(columnColorStripKey(_boardHomeId)), findsOneWidget);
        expect(find.byKey(cardColorStripKey(_card1Id)), findsOneWidget);
        expect(find.byKey(cardColorStripKey(_card2Id)), findsNothing);

        // Read-only restrictions: no menus, no add buttons, no Draggable/DragTarget.
        expect(find.byTooltip('Действия с доской'), findsNothing);
        expect(find.byTooltip('Действия с колонкой'), findsNothing);
        expect(find.byTooltip('Действия с карточкой'), findsNothing);
        expect(find.text('Добавить колонку'), findsNothing);
        expect(find.text('Добавить карточку'), findsNothing);
        expect(find.byType(Draggable<Object>), findsNothing);
        expect(find.byType(DragTarget<Object>), findsNothing);

        // Tap card -> opens read-only CardPreviewDialog, then navigate via
        // button.
        await tester.tap(find.text('Отчёт'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Доска: Работа'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Удалить'), findsNothing);
        expect(find.text('Закрыть'), findsOneWidget);
        expect(find.text('Перейти к доске'), findsOneWidget);

        await tester.tap(find.text('Перейти к доске'));
        await tester.pumpAndSettle();
        expect(find.text('opened:$_boardWorkId'), findsOneWidget);
      },
    );

    testWidgets('клик по заголовку колонки открывает исходную доску', (
      tester,
    ) async {
      final harness = _TodayHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      final homeBoard = _board(
        id: _boardHomeId,
        title: 'Личное',
        colorHex: '#519839',
        position: 1024,
      );
      final card2 = _card(
        id: _card2Id,
        listId: _listHomeId,
        title: 'Купить молоко',
        description: '',
      );

      await harness.showToday(
        tester,
        TodayBoard(
          columns: [
            TodayBoardColumn(board: homeBoard, cards: [card2]),
          ],
        ),
      );

      await tester.tap(find.text('Личное'));
      await tester.pumpAndSettle();
      expect(find.text('opened:$_boardHomeId'), findsOneWidget);
    });

    testWidgets(
      'Scenario: Прямой переход на /boards/today при выключенной настройке '
      'редиректит на /boards',
      (tester) async {
        final harness = _TodayHarness(initialShowTodayBoard: false);
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await tester.pumpAndSettle();

        expect(find.text('boards_root'), findsOneWidget);
      },
    );

    testWidgets('отключение настройки поверх открытого /settings не прерывает '
        'настройки и редиректит на /boards после возврата Назад', (
      tester,
    ) async {
      final harness = _TodayHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showToday(tester, const TodayBoard(columns: []));

      unawaited(harness.router.push('/settings'));
      await tester.pumpAndSettle();
      expect(find.text('settings_root'), findsOneWidget);

      harness.preferencesStream.add(const Right(UserPreferences.defaults));
      await tester.pumpAndSettle();
      expect(find.text('settings_root'), findsOneWidget);
      expect(find.text('boards_root'), findsNothing);

      harness.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('boards_root'), findsOneWidget);
    });

    testWidgets(
      'ошибка настроек показывает сообщение и не редиректит на /boards',
      (tester) async {
        final harness = _TodayHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showToday(tester, const TodayBoard(columns: []));

        harness.preferencesStream.add(
          const Left(SettingsFailure.databaseFailure()),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Не удалось сохранить или прочитать настройки'),
          findsOneWidget,
        );
        expect(find.text('На сегодня нет задач в работе'), findsOneWidget);
        expect(find.text('boards_root'), findsNothing);
      },
    );

    testWidgets(
      'ошибка настроек при старте показывает сообщение на пустом экране без '
      'редиректа',
      (tester) async {
        final harness = _TodayHarness(emitInitialPreferences: false);
        addTearDown(harness.dispose);
        await harness.pump(tester);

        harness.preferencesStream.add(
          const Left(SettingsFailure.databaseFailure()),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Не удалось сохранить или прочитать настройки'),
          findsOneWidget,
        );
        expect(find.text('boards_root'), findsNothing);
      },
    );

    testWidgets('бейдж прогресса чек-листа на плитках и read-only чек-лист с '
        'зачёркиванием в CardPreviewDialog + реактивное обновление', (
      tester,
    ) async {
      final harness = _TodayHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      final work = _board(
        id: _boardWorkId,
        title: 'Работа',
        colorHex: '#0079BF',
        position: 1024,
      );
      const c1Id = '123e4567-e89b-42d3-a456-426614174031';
      const c2Id = '123e4567-e89b-42d3-a456-426614174032';
      const c3Id = '123e4567-e89b-42d3-a456-426614174033';

      final noChecklist = _card(
        id: c1Id,
        listId: _listWorkId,
        title: 'Без чек-листа',
        description: '',
      );
      final partialChecklist = _card(
        id: c2Id,
        listId: _listWorkId,
        title: 'Релиз',
        description: 'Описание релиза',
        checklistItems: [
          _checklistItem(
            '123e4567-e89b-42d3-a456-426614174101',
            c2Id,
            'Сборка',
            isCompleted: true,
            position: 1024,
          ),
          _checklistItem(
            '123e4567-e89b-42d3-a456-426614174102',
            c2Id,
            'Тесты',
            isCompleted: false,
            position: 2048,
          ),
        ],
      );
      final doneChecklist = _card(
        id: c3Id,
        listId: _listWorkId,
        title: 'Готовая',
        description: '',
        checklistItems: [
          _checklistItem(
            '123e4567-e89b-42d3-a456-426614174103',
            c3Id,
            'Проверено',
            isCompleted: true,
            position: 1024,
          ),
        ],
      );

      await harness.showToday(
        tester,
        TodayBoard(
          columns: [
            TodayBoardColumn(
              board: work,
              cards: [noChecklist, partialChecklist, doneChecklist],
            ),
          ],
        ),
      );

      expect(find.byKey(cardChecklistBadgeKey(c1Id)), findsNothing);
      expect(find.byKey(cardChecklistBadgeKey(c2Id)), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.byKey(cardChecklistBadgeKey(c3Id)), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      final doneBadge = tester.widget<DecoratedBox>(
        find.byKey(cardChecklistBadgeKey(c3Id)),
      );
      expect(
        (doneBadge.decoration as BoxDecoration).color,
        completedChecklistColor,
      );

      // Open read-only preview dialog for 'Релиз'.
      await tester.tap(find.text('Релиз'));
      await tester.pumpAndSettle();

      expect(find.text('Чек-лист'), findsOneWidget);
      expect(
        find.byKey(const Key('preview-checklist-progress')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('preview-checklist-progress-bar')),
        findsOneWidget,
      );
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        tester.widget<Text>(find.text('Сборка')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(
        tester.widget<Text>(find.text('Тесты')).style?.decoration,
        isNot(TextDecoration.lineThrough),
      );

      await tester.tap(find.text('Закрыть'));
      await tester.pumpAndSettle();

      // Reactive update from TodayBoardService updates badge to 2/2.
      await harness.showToday(
        tester,
        TodayBoard(
          columns: [
            TodayBoardColumn(
              board: work,
              cards: [
                noChecklist,
                partialChecklist.copyWith(
                  checklistItems: [
                    partialChecklist.checklistItems[0],
                    partialChecklist.checklistItems[1].copyWith(
                      isCompleted: true,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2/2'), findsOneWidget);
    });

    testWidgets('CardPreviewDialog ограничивает ширину <= 50% экрана при '
        'длинном заголовке, переносит слова и остаётся read-only с '
        'компактными строками чек-листа', (tester) async {
      final harness = _TodayHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      final work = _board(
        id: _boardWorkId,
        title: 'Очень длинное название доски для проверки переноса',
        colorHex: '#0079BF',
        position: 1024,
      );
      final longTitle = 'А' * 100;
      final longItem1 = 'Первый пункт ${'слово ' * 15}';
      final longItem2 = 'Второй_${'x' * 80}';
      final card = _card(
        id: _card1Id,
        listId: _listWorkId,
        title: longTitle,
        description: 'Очень длинное описание ${'текст ' * 20}',
        checklistItems: [
          _checklistItem(
            '123e4567-e89b-42d3-a456-426614174201',
            _card1Id,
            longItem1,
            isCompleted: true,
            position: 1024,
          ),
          _checklistItem(
            '123e4567-e89b-42d3-a456-426614174202',
            _card1Id,
            longItem2,
            isCompleted: false,
            position: 2048,
          ),
        ],
      );

      await harness.showToday(
        tester,
        TodayBoard(
          columns: [
            TodayBoardColumn(board: work, cards: [card]),
          ],
        ),
      );

      for (final width in const [800.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(width, 800));
        await tester.pump();
        await tester.tap(find.text(longTitle));
        await tester.pumpAndSettle();

        final dialogSize = tester.getSize(
          find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(dialogSize.width, lessThanOrEqualTo(width * 0.5 + 0.1));
        expect(tester.takeException(), isNull);
        expect(find.byType(Draggable<Object>), findsNothing);
        expect(find.byIcon(Icons.drag_indicator), findsNothing);
        expect(find.byType(Checkbox), findsNothing);
        expect(find.byType(TextField), findsNothing);

        await tester.tap(find.text('Закрыть'));
        await tester.pumpAndSettle();
      }
      await tester.binding.setSurfaceSize(null);
    });
  });
}

ChecklistItem _checklistItem(
  String id,
  String cardId,
  String title, {
  required bool isCompleted,
  required double position,
}) {
  return ChecklistItem(
    id: UniqueId.fromTrustedString(id),
    cardId: UniqueId.fromTrustedString(cardId),
    title: ChecklistItemTitle.fromTrustedString(title),
    isCompleted: isCompleted,
    position: Position.fromTrustedDouble(position),
  );
}

Board _board({
  required String id,
  required String title,
  required String colorHex,
  required double position,
}) {
  return Board(
    id: UniqueId.fromTrustedString(id),
    ownerId: _user.id,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    position: Position.fromTrustedDouble(position),
    createdAt: DateTime.utc(2026, 12, 13),
  );
}

KanbanCard _card({
  required String id,
  required String listId,
  required String title,
  required String description,
  String? colorHex,
  List<ChecklistItem> checklistItems = const <ChecklistItem>[],
}) {
  return KanbanCard(
    id: UniqueId.fromTrustedString(id),
    listId: UniqueId.fromTrustedString(listId),
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(description),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 13),
    color: colorHex == null ? null : BoardColor.fromTrustedString(colorHex),
    checklistItems: checklistItems,
  );
}

final class _TodayHarness {
  new({bool initialShowTodayBoard = true, bool emitInitialPreferences = true}) {
    authService = _MockAuthService();
    when(() => authService.sessionChanges)
        .thenAnswer((_) => const Stream<SessionChange>.empty());
    todayBoardService = _MockTodayBoardService();
    preferencesService = _MockUserPreferencesService();
    urlLauncher = _MockUrlLauncher();
    todayStream =
        StreamController<Either<KanbanFailure, TodayBoard>>.broadcast();
    preferencesStream =
        StreamController<Either<SettingsFailure, UserPreferences>>.broadcast(
          onListen: () {
            if (emitInitialPreferences) {
              preferencesStream.add(
                Right(UserPreferences(showTodayBoard: initialShowTodayBoard)),
              );
            }
          },
        );
    when(() => todayBoardService.watchTodayBoard(any()))
        .thenAnswer((_) => todayStream.stream);
    when(() => preferencesService.watchPreferences(any()))
        .thenAnswer((_) => preferencesStream.stream);

    authBloc = AuthBloc(authService)..emit(AuthState.authenticated(_user));
    router = GoRouter(
      initialLocation: '/boards/today',
      overridePlatformDefaultLocation: true,
      routes: [
        GoRoute(
          path: '/boards',
          builder: (_, _) => const Scaffold(body: Text('boards_root')),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Text('settings_root')),
        ),
        GoRoute(
          path: '/boards/today',
          builder: (_, _) => const TodayBoardPage(),
        ),
        GoRoute(
          path: '/boards/:boardId',
          builder: (_, state) =>
              Scaffold(body: Text('opened:${state.pathParameters['boardId']}')),
        ),
      ],
    );
  }

  late final _MockAuthService authService;
  late final _MockTodayBoardService todayBoardService;
  late final _MockUserPreferencesService preferencesService;
  late final _MockUrlLauncher urlLauncher;
  late final StreamController<Either<KanbanFailure, TodayBoard>> todayStream;
  late final StreamController<Either<SettingsFailure, UserPreferences>>
  preferencesStream;
  late final AuthBloc authBloc;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: authService),
          RepositoryProvider<TodayBoardService>.value(value: todayBoardService),
          RepositoryProvider<UserPreferencesService>.value(
            value: preferencesService,
          ),
          RepositoryProvider<IExternalUrlLauncher>.value(value: urlLauncher),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> showToday(WidgetTester tester, TodayBoard board) async {
    todayStream.add(Right(board));
    await tester.pump();
  }

  Future<void> dispose() async {
    router.dispose();
    await authBloc.close();
    await todayStream.close();
    await preferencesStream.close();
  }
}

final class _MockAuthService extends Mock implements AuthService;

final class _MockTodayBoardService extends Mock implements TodayBoardService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;

final class _MockUrlLauncher extends Mock implements IExternalUrlLauncher;
