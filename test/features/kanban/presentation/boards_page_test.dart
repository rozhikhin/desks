import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/user.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/pages/boards_page.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';
const _newBoardId = '123e4567-e89b-42d3-a456-426614174010';
const _oldBoardId = '123e4567-e89b-42d3-a456-426614174011';

final _user = User(
  id: const UniqueId.fromTrustedString(_userId),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 5, 9),
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Список досок', () {
    testWidgets('не AuthAuthenticated — пустой Scaffold', (tester) async {
      final harness = _BoardsHarness(auth: const AuthState.unauthenticated());
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('Доски'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('пока список грузится виден индикатор', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('У вас пока нет досок'), findsNothing);
    });

    testWidgets('Scenario: Пустой список — текст и кнопка первой доски', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, const []);

      expect(find.text('У вас пока нет досок'), findsOneWidget);
      expect(find.text('Создайте первую доску'), findsOneWidget);
      expect(find.byTooltip('Создать доску'), findsNothing);
      expect(find.text('Доски'), findsOneWidget);
    });

    testWidgets('сетка сохраняет порядок потока, цвет и открывает доску', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final newer = _board(
        id: _newBoardId,
        title: 'Новая',
        colorHex: '#519839',
        createdAt: DateTime.utc(2026, 12, 5, 12),
      );
      final older = _board(
        id: _oldBoardId,
        title: 'Старая',
        colorHex: '#0079BF',
        createdAt: DateTime.utc(2026, 12, 5, 8),
      );
      await harness.pump(tester);
      await harness.showBoards(tester, [newer, older]);

      expect(
        tester.getTopLeft(find.text('Новая')).dx,
        lessThan(tester.getTopLeft(find.text('Старая')).dx),
      );
      expect(
        tester
            .widget<Material>(find.byKey(const ValueKey<String>(_newBoardId)))
            .color,
        const Color(0xFF519839),
      );
      expect(
        tester
            .widget<Material>(find.byKey(const ValueKey<String>(_oldBoardId)))
            .color,
        const Color(0xFF0079BF),
      );

      await tester.tap(find.text('Новая'));
      await _frames(tester);

      expect(find.text('opened:$_newBoardId'), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.text('opened:$_newBoardId')))
            .uri
            .path,
        '/boards/$_newBoardId',
      );
    });

    testWidgets('databaseFailure из watchBoards показывается на экране', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      harness.boards.add(
        const Left<KanbanFailure, List<Board>>(KanbanFailure.databaseFailure()),
      );
      await tester.pump();

      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      expect(find.text('У вас пока нет досок'), findsNothing);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    testWidgets('диалог: цвет по умолчанию #0079BF, подписи, без maxLength', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, const []);
      await tester.tap(find.text('Создайте первую доску'));
      await _frames(tester);

      expect(find.text('Создать доску'), findsOneWidget);
      expect(find.text('Отмена'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Создать'), findsOneWidget);
      _expectNoMaxLength(tester);
      expect(
        tester.widget<TextField>(fieldLabeled('Название')).autofocus,
        isTrue,
      );
      for (final entry in const ['Синий', 'Оранжевый', 'Зелёный', 'Красный']) {
        final chip = tester.widget<ChoiceChip>(
          find.widgetWithText(ChoiceChip, entry),
        );
        expect(chip.selected, entry == 'Синий');
      }
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Синий'))
            .selected,
        isTrue,
      );
    });

    testWidgets(
      'Scenario: Успешное создание — «Зелёный», Enter, доска в сетке',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        final created = _board(
          id: _newBoardId,
          title: 'Работа',
          colorHex: '#519839',
          createdAt: DateTime.utc(2026, 12, 5, 13),
        );
        when(
          () => harness.boardsService.createBoard(
            ownerId: _user.id,
            title: 'Работа',
            colorHex: '#519839',
          ),
        ).thenAnswer((_) async {
          harness.boards.add(Right([created]));
          return Right(created);
        });
        await harness.pump(tester);
        await harness.showBoards(tester, const []);
        await tester.tap(find.text('Создайте первую доску'));
        await _frames(tester);
        await tester.tap(find.widgetWithText(ChoiceChip, 'Зелёный'));
        await tester.pump();
        await tester.enterText(fieldLabeled('Название'), 'Работа');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await _frames(tester);

        expect(find.text('Создать доску'), findsNothing);
        expect(find.text('Работа'), findsOneWidget);
        expect(
          tester
              .widget<Material>(find.byKey(const ValueKey<String>(_newBoardId)))
              .color,
          const Color(0xFF519839),
        );
        verify(
          () => harness.boardsService.createBoard(
            ownerId: _user.id,
            title: 'Работа',
            colorHex: '#519839',
          ),
        ).called(1);
      },
    );

    testWidgets('Escape закрывает диалог без сохранения', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      when(
        () => harness.boardsService.createBoard(
          ownerId: any(named: 'ownerId'),
          title: any(named: 'title'),
          colorHex: any(named: 'colorHex'),
        ),
      ).thenAnswer((_) async => Right(_sampleBoard()));
      await harness.pump(tester);
      await harness.showBoards(tester, const []);
      await tester.tap(find.text('Создайте первую доску'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Работа');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      expect(find.text('Создать доску'), findsNothing);
      verifyNever(
        () => harness.boardsService.createBoard(
          ownerId: any(named: 'ownerId'),
          title: any(named: 'title'),
          colorHex: any(named: 'colorHex'),
        ),
      );
    });

    testWidgets('кнопка «Создать» и Enter игнорируются, пока запрос идёт', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final gate = Completer<Either<KanbanFailure, Board>>();
      when(
        () => harness.boardsService.createBoard(
          ownerId: any(named: 'ownerId'),
          title: any(named: 'title'),
          colorHex: any(named: 'colorHex'),
        ),
      ).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.showBoards(tester, const []);
      await tester.tap(find.text('Создайте первую доску'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Работа');
      await tester.tap(_dialogSubmit());
      await tester.pump();

      expect(_dialogButton(tester).onPressed, isNull);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      await tester.tap(_dialogSubmit(), warnIfMissed: false);
      await tester.showKeyboard(fieldLabeled('Название'));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      verify(
        () => harness.boardsService.createBoard(
          ownerId: any(named: 'ownerId'),
          title: 'Работа',
          colorHex: '#0079BF',
        ),
      ).called(1);

      gate.complete(const Left(KanbanFailure.emptyTitle()));
      await tester.pump();

      expect(find.text('Название не может быть пустым'), findsOneWidget);
      expect(find.text('Создать доску'), findsOneWidget);
    });

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.invalidColor(): 'Выберите цвет из палитры',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('диалог остаётся открытым: ${entry.value}', (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.createBoard(
            ownerId: any(named: 'ownerId'),
            title: any(named: 'title'),
            colorHex: any(named: 'colorHex'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.showBoards(tester, const []);
        await tester.tap(find.text('Создайте первую доску'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Работа');
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Создать доску'), findsOneWidget);
        _expectNoMaxLength(tester);
      });
    }

    testWidgets('кнопка в AppBar не дублирует заголовок диалога', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      expect(find.byTooltip('Создать доску'), findsOneWidget);
      expect(find.text('Создать доску'), findsNothing);

      await tester.tap(find.byTooltip('Создать доску'));
      await _frames(tester);

      expect(find.text('Создать доску'), findsOneWidget);
    });

    testWidgets(
      'после отмены с ошибкой повторно открытый диалог не показывает старую '
      'ошибку',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.createBoard(
            ownerId: any(named: 'ownerId'),
            title: any(named: 'title'),
            colorHex: any(named: 'colorHex'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.showBoards(tester, const []);

        await tester.tap(find.text('Создайте первую доску'));
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        expect(find.text('Создать доску'), findsNothing);

        await tester.tap(find.text('Создайте первую доску'));
        await _frames(tester);
        expect(find.text('Создать доску'), findsOneWidget);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Выход', () {
    testWidgets('Scenario: Сессию не удалось удалить — '
        'кнопка блокируется, сообщение скрывается и показывается снова', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      var gate = Completer<Either<AuthFailure, Unit>>();
      when(() => harness.authService.logout()).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.showBoards(tester, const []);

      await tester.tap(find.widgetWithText(TextButton, 'Выйти'));
      await tester.pump();

      expect(find.text('Не удалось изменить сохранённую сессию'), findsNothing);
      expect(_logoutButton(tester).onPressed, isNull);
      expect(
        find.descendant(
          of: find.byKey(const Key('logout_button')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      gate.complete(const Left(AuthFailure.storageFailure()));
      await tester.pump();

      expect(
        find.text('Не удалось изменить сохранённую сессию'),
        findsOneWidget,
      );
      expect(_logoutButton(tester).onPressed, isNotNull);

      gate = Completer<Either<AuthFailure, Unit>>();
      await tester.tap(find.widgetWithText(TextButton, 'Выйти'));
      await tester.pump();

      expect(find.text('Не удалось изменить сохранённую сессию'), findsNothing);
      expect(_logoutButton(tester).onPressed, isNull);

      gate.complete(const Left(AuthFailure.storageFailure()));
      await tester.pump();

      expect(
        find.text('Не удалось изменить сохранённую сессию'),
        findsOneWidget,
      );
    });
  });
}

Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Finder fieldLabeled(String label) {
  return find.byWidgetPredicate((widget) {
    if (widget is! TextField) {
      return false;
    }
    final decoration = widget.decoration;
    return decoration is InputDecoration && decoration.labelText == label;
  });
}

void _expectNoMaxLength(WidgetTester tester) {
  final fields = tester.widgetList<TextField>(find.byType(TextField));
  expect(fields, isNotEmpty);
  for (final field in fields) {
    expect(field.maxLength, isNull);
  }
}

Finder _dialogSubmit() {
  return find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(FilledButton),
  );
}

FilledButton _dialogButton(WidgetTester tester) {
  return tester.widget<FilledButton>(_dialogSubmit());
}

TextButton _logoutButton(WidgetTester tester) {
  return tester.widget<TextButton>(find.byKey(const Key('logout_button')));
}

Board _sampleBoard() {
  return _board(
    id: _oldBoardId,
    title: 'Старая',
    colorHex: '#0079BF',
    createdAt: DateTime.utc(2026, 12, 5, 8),
  );
}

Board _board({
  required String id,
  required String title,
  required String colorHex,
  required DateTime createdAt,
}) {
  return Board(
    id: UniqueId.fromTrustedString(id),
    ownerId: _user.id,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    createdAt: createdAt,
  );
}

final class _BoardsHarness {
  new({AuthState? auth}) {
    authService = _MockAuthService();
    boardsService = _MockBoardsService();
    boardDetailService = _MockBoardDetailService();
    boards = StreamController<Either<KanbanFailure, List<Board>>>.broadcast();
    when(() => boardsService.watchBoards(any()))
        .thenAnswer((_) => boards.stream);
    when(
      () => boardDetailService.watchBoard(
        ownerId: any(named: 'ownerId'),
        boardId: any(named: 'boardId'),
      ),
    ).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
    );
    authBloc = AuthBloc(authService);
    final state = auth ?? AuthState.authenticated(_user);
    if (state is! AuthUnknown) {
      authBloc.emit(state);
    }
    router = GoRouter(
      initialLocation: '/boards',
      overridePlatformDefaultLocation: true,
      routes: [
        GoRoute(path: '/boards', builder: (_, _) => const BoardsPage()),
        GoRoute(
          path: '/boards/:boardId',
          builder: (_, state) {
            return Scaffold(
              body: Text('opened:${state.pathParameters['boardId']}'),
            );
          },
        ),
      ],
    );
  }

  late final _MockAuthService authService;
  late final _MockBoardsService boardsService;
  late final _MockBoardDetailService boardDetailService;
  late final StreamController<Either<KanbanFailure, List<Board>>> boards;
  late final AuthBloc authBloc;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: authService),
          RepositoryProvider<BoardsService>.value(value: boardsService),
          RepositoryProvider<BoardDetailService>.value(
            value: boardDetailService,
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> showBoards(WidgetTester tester, List<Board> items) async {
    boards.add(Right(items));
    await tester.pump();
  }

  Future<void> dispose() async {
    router.dispose();
    await authBloc.close();
    await boards.close();
  }
}

final class _MockAuthService extends Mock implements AuthService;

final class _MockBoardsService extends Mock implements BoardsService;

final class _MockBoardDetailService extends Mock implements BoardDetailService;
