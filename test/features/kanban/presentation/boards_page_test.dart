import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/pages/boards_page.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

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

    testWidgets('длинное название доски (100 символов) не переполняет плитку', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final longTitle = 'Длинное название доски ${'А' * 77}';
      expect(longTitle.length, 100);
      final board = _board(
        id: _newBoardId,
        title: longTitle,
        colorHex: '#0079BF',
        createdAt: DateTime.utc(2026, 12, 5, 12),
      );
      await harness.pump(tester);
      await harness.showBoards(tester, [board]);

      final titleWidget = tester.widget<Text>(find.text(longTitle));
      expect(titleWidget.overflow, TextOverflow.ellipsis);
      expect(titleWidget.maxLines, 3);
      expect(tester.takeException(), isNull);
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

    testWidgets('databaseFailure при уже показанных досках оставляет плитку '
        'и текст ошибки', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      harness.boards.add(
        const Left<KanbanFailure, List<Board>>(KanbanFailure.databaseFailure()),
      );
      await tester.pump();

      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      expect(find.text('Старая'), findsOneWidget);
    });

    testWidgets(
      'ошибка настроек показывается на /boards, не скрывая доски пользователя',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        harness.preferences.add(const Left(SettingsFailure.databaseFailure()));
        await tester.pump();

        expect(
          find.text('Не удалось сохранить или прочитать настройки'),
          findsOneWidget,
        );
        expect(find.text('Старая'), findsOneWidget);
      },
    );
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

    testWidgets('Escape и «Отмена» не закрывают диалог, пока отправка идёт', (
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

      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Отмена'))
            .onPressed,
        isNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(find.text('Создать доску'), findsOneWidget);

      gate.complete(Right(_sampleBoard()));
      await _frames(tester);
      expect(find.text('Создать доску'), findsNothing);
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

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    testWidgets('нажатие на меню плитки доски не открывает доску', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      await tester.tap(_boardMenuButton(_oldBoardId));
      await _frames(tester);

      expect(find.text('Переименовать'), findsOneWidget);
      expect(find.text('Изменить цвет'), findsOneWidget);
      expect(find.text('Удалить'), findsOneWidget);
      expect(find.text('opened:$_oldBoardId'), findsNothing);
      expect(find.byType(BoardsPage), findsOneWidget);
    });

    testWidgets('Scenario: Успешное переименование — предзаполнение, '
        'Enter, без maxLength', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final original = _board(
        id: _oldBoardId,
        title: 'Работа',
        colorHex: '#0079BF',
        createdAt: DateTime.utc(2026, 12, 5, 8),
      );
      final renamed = _board(
        id: _oldBoardId,
        title: 'Дом',
        colorHex: '#0079BF',
        createdAt: DateTime.utc(2026, 12, 5, 8),
      );
      when(
        () => harness.boardsService.renameBoard(
          ownerId: _user.id,
          boardId: const UniqueId.fromTrustedString(_oldBoardId),
          title: 'Дом',
        ),
      ).thenAnswer((_) async {
        harness.boards.add(Right([renamed]));
        return const Right(unit);
      });
      await harness.pump(tester);
      await harness.showBoards(tester, [original]);

      await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');

      expect(find.text('Переименовать доску'), findsOneWidget);
      expect(find.text('Отмена'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Сохранить'), findsOneWidget);
      final field = tester.widget<TextField>(fieldLabeled('Название'));
      expect(field.controller?.text, 'Работа');
      expect(field.autofocus, isTrue);
      _expectNoMaxLength(tester);

      await tester.enterText(fieldLabeled('Название'), 'Дом');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _frames(tester);

      expect(find.text('Переименовать доску'), findsNothing);
      expect(find.text('Дом'), findsOneWidget);
      verify(
        () => harness.boardsService.renameBoard(
          ownerId: _user.id,
          boardId: const UniqueId.fromTrustedString(_oldBoardId),
          title: 'Дом',
        ),
      ).called(1);
    });

    testWidgets('Escape закрывает «Переименовать доску» без сохранения', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');
      await tester.enterText(fieldLabeled('Название'), 'Новое');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      expect(find.text('Переименовать доску'), findsNothing);
      verifyNever(
        () => harness.boardsService.renameBoard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          title: any(named: 'title'),
        ),
      );
    });

    testWidgets('«Сохранить» и Enter игнорируются, пока переименование идёт', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final gate = Completer<Either<KanbanFailure, Unit>>();
      when(
        () => harness.boardsService.renameBoard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');
      await tester.enterText(fieldLabeled('Название'), 'Дом');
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
        () => harness.boardsService.renameBoard(
          ownerId: _user.id,
          boardId: const UniqueId.fromTrustedString(_oldBoardId),
          title: 'Дом',
        ),
      ).called(1);

      gate.complete(const Left(KanbanFailure.emptyTitle()));
      await tester.pump();

      expect(find.text('Название не может быть пустым'), findsOneWidget);
      expect(find.text('Переименовать доску'), findsOneWidget);
    });

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.boardNotFound(): 'Доска не найдена',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('«Переименовать доску» показывает: ${entry.value}', (
        tester,
      ) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.renameBoard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Переименовать доску'), findsOneWidget);
        _expectNoMaxLength(tester);
      });
    }

    testWidgets(
      'после отмены «Переименовать доску» с ошибкой повторное открытие без '
      'старой ошибки',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.renameBoard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');
        await tester.tap(_dialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        await _openBoardMenuAction(tester, _oldBoardId, 'Переименовать');
        expect(find.text('Переименовать доску'), findsOneWidget);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Изменение цвета', () {
    testWidgets(
      'Scenario: Успешная смена цвета — предвыбор текущего, без «Без цвета», '
      'сохраняет и перекрашивает плитку',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        final original = _board(
          id: _oldBoardId,
          title: 'Работа',
          colorHex: '#0079BF',
          createdAt: DateTime.utc(2026, 12, 5, 8),
        );
        final recolored = _board(
          id: _oldBoardId,
          title: 'Работа',
          colorHex: '#89609E',
          createdAt: DateTime.utc(2026, 12, 5, 8),
        );
        when(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            colorHex: '#89609E',
          ),
        ).thenAnswer((_) async {
          harness.boards.add(Right([recolored]));
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.showBoards(tester, [original]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');

        expect(find.text('Цвет доски'), findsOneWidget);
        expect(find.text('Без цвета'), findsNothing);
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Синий'))
              .selected,
          isTrue,
        );

        await tester.tap(find.widgetWithText(ChoiceChip, 'Фиолетовый'));
        await tester.pump();
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Цвет доски'), findsNothing);
        expect(
          tester
              .widget<Material>(find.byKey(const ValueKey<String>(_oldBoardId)))
              .color,
          const Color(0xFF89609E),
        );
        verify(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            colorHex: '#89609E',
          ),
        ).called(1);
      },
    );

    testWidgets(
      'Scenario: Отмена смены цвета — Отмена и Escape не вызывают сервис',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Красный'));
        await tester.pump();
        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        expect(find.text('Цвет доски'), findsNothing);

        await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(find.text('Цвет доски'), findsNothing);

        verifyNever(
          () => harness.boardsService.updateBoardColor(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            colorHex: any(named: 'colorHex'),
          ),
        );
      },
    );

    testWidgets('«Сохранить» и Escape блокируются во время смены цвета, ошибки '
        'показываются и очищаются', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      final gate = Completer<Either<KanbanFailure, Unit>>();
      when(
        () => harness.boardsService.updateBoardColor(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          colorHex: any(named: 'colorHex'),
        ),
      ).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Красный'));
      await tester.pump();
      await tester.tap(_dialogSubmit());
      await _frames(tester);

      expect(_dialogButton(tester).onPressed, isNull);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Отмена'))
            .onPressed,
        isNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(find.text('Цвет доски'), findsOneWidget);

      gate.complete(const Left(KanbanFailure.databaseFailure()));
      await tester.pump();
      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);

      await tester.tap(find.text('Отмена'));
      await _frames(tester);
      await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
      expect(find.text('Не удалось сохранить изменения'), findsNothing);
    });

    testWidgets(
      'кнопка «Сохранить» неактивна, пока цвет совпадает с исходным, и '
      'активируется после выбора другого цвета',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
        expect(_dialogButton(tester).onPressed, isNull);

        await tester.tap(_dialogSubmit(), warnIfMissed: false);
        await tester.pump();
        verifyNever(
          () => harness.boardsService.updateBoardColor(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            colorHex: any(named: 'colorHex'),
          ),
        );

        await tester.tap(find.widgetWithText(ChoiceChip, 'Зелёный'));
        await tester.pump();
        expect(_dialogButton(tester).onPressed, isNotNull);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Синий'));
        await tester.pump();
        expect(_dialogButton(tester).onPressed, isNull);
      },
    );

    testWidgets(
      'цвет доски вне палитры сбрасывается на Синий и позволяет сохранить',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            colorHex: '#0079BF',
          ),
        ).thenAnswer((_) async => const Right(unit));
        await harness.pump(tester);
        await harness.showBoards(tester, [
          _board(
            id: _oldBoardId,
            title: 'Работа',
            colorHex: '#123456',
            createdAt: DateTime.utc(2026, 12, 5, 8),
          ),
        ]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Изменить цвет');
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Синий'))
              .selected,
          isTrue,
        );
        expect(_dialogButton(tester).onPressed, isNotNull);

        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Цвет доски'), findsNothing);
        verify(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            colorHex: '#0079BF',
          ),
        ).called(1);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    testWidgets(
      'Scenario: Отмена — точный текст, «Отмена» и Escape не удаляют доску',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');

        expect(find.text('Удалить доску?'), findsOneWidget);
        expect(
          find.text(
            'Доска и все её колонки и карточки будут удалены без возможности '
            'восстановления.',
          ),
          findsOneWidget,
        );
        expect(find.text('Отмена'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Удалить'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        expect(find.text('Удалить доску?'), findsNothing);

        await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(find.text('Удалить доску?'), findsNothing);

        verifyNever(
          () => harness.boardsService.deleteBoard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
          ),
        );
      },
    );

    testWidgets(
      'Scenario: Подтверждение — вызывает deleteBoard и закрывает диалог',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.deleteBoard(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
          ),
        ).thenAnswer((_) async {
          harness.boards.add(const Right<KanbanFailure, List<Board>>([]));
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Удалить доску?'), findsNothing);
        expect(find.text('У вас пока нет досок'), findsOneWidget);
        verify(
          () => harness.boardsService.deleteBoard(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
          ),
        ).called(1);
      },
    );

    testWidgets(
      '«Удалить» блокируется с индикатором, повторный клик игнорируется',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.boardsService.deleteBoard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');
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
        await tester.pump();

        verify(
          () => harness.boardsService.deleteBoard(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.databaseFailure()));
        await tester.pump();

        expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
        expect(find.text('Удалить доску?'), findsOneWidget);
      },
    );

    testWidgets('ошибка в «Удалить доску?» очищается при повторном открытии', (
      tester,
    ) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      when(
        () => harness.boardsService.deleteBoard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');
      await tester.tap(_dialogSubmit());
      await tester.pump();
      expect(find.text('Доска не найдена'), findsOneWidget);

      await tester.tap(find.text('Отмена'));
      await _frames(tester);

      await _openBoardMenuAction(tester, _oldBoardId, 'Удалить');
      expect(find.text('Удалить доску?'), findsOneWidget);
      expect(find.text('Доска не найдена'), findsNothing);
    });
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

    testWidgets('переход в доску очищает устаревшую ошибку выхода', (
      tester,
    ) async {
      final harness = _BoardsHarness(
        auth: AuthState.authenticated(
          _user,
          failure: const AuthFailure.storageFailure(),
        ),
      );
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.showBoards(tester, [_sampleBoard()]);

      expect(
        find.text('Не удалось изменить сохранённую сессию'),
        findsOneWidget,
      );

      await tester.tap(find.text('Старая'));
      await _frames(tester);

      expect(find.text('opened:$_oldBoardId'), findsOneWidget);
      expect(harness.authBloc.state, AuthState.authenticated(_user));
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Перестановка досок', () {
    testWidgets(
      'Scenario: Перенос доски в начало сетки — показывает индикатор вставки '
      'и вызывает reorderBoards',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.reorderBoards(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Right(unit));

        await harness.pump(tester);
        await harness.showBoards(tester, [
          _board(
            id: _newBoardId,
            title: 'Первая',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: DateTime.utc(2026, 12, 5, 12),
          ),
          _board(
            id: _oldBoardId,
            title: 'Вторая',
            colorHex: '#519839',
            position: 2048,
            createdAt: DateTime.utc(2026, 12, 5, 8),
          ),
        ]);

        final from = tester.getCenter(find.byKey(const ValueKey(_oldBoardId)));
        final to = tester.getCenter(
          find.byKey(boardDropBeforeKey(_newBoardId)),
        );
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(to);
        await tester.pump();

        expect(find.byKey(boardInsertionIndicatorKey), findsOneWidget);

        await gesture.up();
        await _frames(tester);

        expect(find.byKey(boardInsertionIndicatorKey), findsNothing);
        verify(
          () => harness.boardsService.reorderBoards(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            targetIndex: 0,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'Scenario: Отмена жеста или перенос на прежнее место — no-op без '
      'вызова reorderBoards',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [
          _board(
            id: _newBoardId,
            title: 'Первая',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: DateTime.utc(2026, 12, 5, 12),
          ),
          _board(
            id: _oldBoardId,
            title: 'Вторая',
            colorHex: '#519839',
            position: 2048,
            createdAt: DateTime.utc(2026, 12, 5, 8),
          ),
        ]);

        // Перенос на собственный правый край (прежнее место -> no-op)
        final from = tester.getCenter(find.byKey(const ValueKey(_newBoardId)));
        final sameAfter = tester.getCenter(
          find.byKey(boardDropAfterKey(_newBoardId)),
        );
        final g1 = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await g1.moveTo(sameAfter);
        await tester.pump();
        expect(find.byKey(boardInsertionIndicatorKey), findsNothing);
        await g1.up();
        await _frames(tester);

        // Отпускание вне цели (на AppBar)
        final g2 = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await g2.moveTo(const Offset(100, 16));
        await tester.pump();
        await g2.up();
        await _frames(tester);

        verifyNever(
          () => harness.boardsService.reorderBoards(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    testWidgets(
      'лёгкий сдвиг мыши на кнопке меню «Действия с доской» открывает меню без '
      'перетаскивания доски',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, [_sampleBoard()]);

        final buttonCenter = tester.getCenter(
          find.byTooltip('Действия с доской'),
        );
        final gesture = await tester.startGesture(
          buttonCenter,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(buttonCenter + const Offset(4, 3));
        await tester.pump();
        await gesture.up();
        await _frames(tester);

        expect(find.text('Переименовать'), findsOneWidget);
        expect(find.text('Изменить цвет'), findsOneWidget);
        expect(find.text('Удалить'), findsOneWidget);
        verifyNever(
          () => harness.boardsService.reorderBoards(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    testWidgets(
      'Scenario: Отказ записи при перестановке доски — откатывает порядок и '
      'показывает «Не удалось сохранить изменения»',
      (tester) async {
        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.reorderBoards(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

        await harness.pump(tester);
        await harness.showBoards(tester, [
          _board(
            id: _newBoardId,
            title: 'Первая',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: DateTime.utc(2026, 12, 5, 12),
          ),
          _board(
            id: _oldBoardId,
            title: 'Вторая',
            colorHex: '#519839',
            position: 2048,
            createdAt: DateTime.utc(2026, 12, 5, 8),
          ),
        ]);

        final from = tester.getCenter(find.byKey(const ValueKey(_oldBoardId)));
        final to = tester.getCenter(
          find.byKey(boardDropBeforeKey(_newBoardId)),
        );
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(to);
        await tester.pump();
        await gesture.up();
        await _frames(tester);

        expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey(_newBoardId))).dx,
          lessThan(
            tester.getTopLeft(find.byKey(const ValueKey(_oldBoardId))).dx,
          ),
        );
      },
    );

    testWidgets(
      'автопрокрутка сетки досок у нижнего края сдвигается при переполнении',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(640, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        final manyBoards = [
          for (var i = 0; i < 12; i++)
            _board(
              id: '123e4567-e89b-42d3-a456-4266141740${10 + i}',
              title: 'Доска $i',
              colorHex: '#0079BF',
              position: (i + 1) * 1024.0,
              createdAt: DateTime.utc(2026, 12, 5, 12),
            ),
        ];
        await harness.showBoards(tester, manyBoards);

        final scrollable = find.byType(Scrollable);
        final controller = tester.widget<Scrollable>(scrollable).controller!;
        expect(controller.position.maxScrollExtent, greaterThan(50));

        final firstBoardId = manyBoards.first.id.getOrCrash();
        final from = tester.getCenter(
          find.byKey(ValueKey<String>(firstBoardId)),
        );
        final rect = tester.getRect(scrollable);
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(Offset(rect.center.dx, rect.bottom - 4));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));

        expect(controller.offset, greaterThan(0));
        await gesture.cancel();
        await tester.pump();
      },
    );

    testWidgets(
      'автопрокрутка вверх продолжается при выходе курсора выше сетки (AppBar) '
      'и останавливается после завершения жеста',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(640, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final harness = _BoardsHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        final manyBoards = [
          for (var i = 0; i < 12; i++)
            _board(
              id: '123e4567-e89b-42d3-a456-4266141740${10 + i}',
              title: 'Доска $i',
              colorHex: '#0079BF',
              position: (i + 1) * 1024.0,
              createdAt: DateTime.utc(2026, 12, 5, 12),
            ),
        ];
        await harness.showBoards(tester, manyBoards);

        final scrollable = find.byType(Scrollable);
        final controller = tester.widget<Scrollable>(scrollable).controller!;
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pump();
        final startOffset = controller.offset;
        expect(startOffset, greaterThan(50));

        final lastBoardId = manyBoards.last.id.getOrCrash();
        final from = tester.getCenter(
          find.byKey(ValueKey<String>(lastBoardId)),
        );
        final rect = tester.getRect(scrollable);
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        // Move cursor above the grid (onto AppBar, inside horizontal bounds).
        await gesture.moveTo(Offset(rect.center.dx, rect.top - 24));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));

        final scrolledOffset = controller.offset;
        expect(scrolledOffset, lessThan(startOffset));

        await gesture.up();
        await _frames(tester);
        await tester.pump(const Duration(milliseconds: 160));
        expect(controller.offset, scrolledOffset);
      },
    );

    testWidgets('изменение списка досок во время перетаскивания пересчитывает '
        'targetIndex по актуальному индексу источника', (tester) async {
      final harness = _BoardsHarness();
      addTearDown(harness.dispose);
      const thirdId = '123e4567-e89b-42d3-a456-426614174099';
      when(
        () => harness.boardsService.reorderBoards(
          ownerId: _user.id,
          boardId: const UniqueId.fromTrustedString(_oldBoardId),
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Right(unit));

      final first = _board(
        id: _newBoardId,
        title: 'Первая',
        colorHex: '#0079BF',
        position: 1024,
        createdAt: DateTime.utc(2026, 12, 5, 12),
      );
      final dragged = _board(
        id: _oldBoardId,
        title: 'Вторая',
        colorHex: '#519839',
        position: 2048,
        createdAt: DateTime.utc(2026, 12, 5, 8),
      );
      final prepended = _board(
        id: thirdId,
        title: 'Свежая',
        colorHex: '#D29034',
        position: 512,
        createdAt: DateTime.utc(2026, 12, 5, 13),
      );

      await harness.pump(tester);
      await harness.showBoards(tester, [first, dragged]);

      final from = tester.getCenter(find.byKey(const ValueKey(_oldBoardId)));
      final gesture = await tester.startGesture(
        from,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      // Start dragging before the background snapshot updates the grid.
      await gesture.moveTo(from + const Offset(12, 0));
      await tester.pump();

      // While dragging `_oldBoardId`, a new board is prepended at index 0.
      // Live indices are now: prepended (0), first (1), dragged (2).
      await harness.showBoards(tester, [prepended, first, dragged]);

      final toBeforeFirst = tester.getCenter(
        find.byKey(boardDropBeforeKey(_newBoardId)),
      );
      await gesture.moveTo(toBeforeFirst);
      await tester.pump();
      await gesture.up();
      await _frames(tester);

      verify(
        () => harness.boardsService.reorderBoards(
          ownerId: _user.id,
          boardId: const UniqueId.fromTrustedString(_oldBoardId),
          targetIndex: 1,
        ),
      ).called(1);
    });
  });

  group('openspec/specs/kanban/boards.md — Виртуальная доска «Сегодня»', () {
    testWidgets(
      'Scenario: Системная плитка «Сегодня» на /boards — всегда первая, '
      'красная, без меню и Draggable, открывает /boards/today',
      (tester) async {
        final harness = _BoardsHarness(initialShowTodayBoard: true);
        addTearDown(harness.dispose);
        final first = _board(
          id: _newBoardId,
          title: 'Работа',
          colorHex: '#0079BF',
          position: 1024,
          createdAt: DateTime.utc(2026, 12, 5, 12),
        );
        final second = _board(
          id: _oldBoardId,
          title: 'Личное',
          colorHex: '#519839',
          position: 2048,
          createdAt: DateTime.utc(2026, 12, 5, 8),
        );
        when(
          () => harness.boardsService.reorderBoards(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        ).thenAnswer((_) async => const Right(unit));

        await harness.pump(tester);
        await harness.showBoards(tester, [first, second]);

        final todayTile = find.byKey(
          const ValueKey<String>('today-board-tile'),
        );
        expect(todayTile, findsOneWidget);
        expect(find.text('Сегодня'), findsOneWidget);

        final todayMaterial = tester.widget<Material>(todayTile);
        expect(todayMaterial.color, colorFromBoardHex('#B04632'));

        // Positioned before user boards (top-left).
        final todayTopLeft = tester.getTopLeft(todayTile);
        final workTopLeft = tester.getTopLeft(
          find.byKey(const ValueKey<String>(_newBoardId)),
        );
        expect(todayTopLeft.dx, lessThan(workTopLeft.dx));

        // No menu button and no Draggable/DragTarget on Today tile.
        expect(
          find.descendant(
            of: todayTile,
            matching: find.byTooltip('Действия с доской'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: todayTile,
            matching: find.byType(Draggable<BoardDragData>),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: todayTile,
            matching: find.byType(DragTarget<BoardDragData>),
          ),
          findsNothing,
        );

        // Dragging user board onto Today tile is rejected (no reorderBoards).
        final fromSecond = tester.getCenter(
          find.byKey(const ValueKey<String>(_oldBoardId)),
        );
        final gestureOnToday = await tester.startGesture(
          fromSecond,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gestureOnToday.moveTo(tester.getCenter(todayTile));
        await tester.pump();
        await gestureOnToday.up();
        await _frames(tester);

        verifyNever(
          () => harness.boardsService.reorderBoards(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );

        // Dragging user board 'Личное' before 'Работа' passes targetIndex: 0
        // (no index shift caused by Today tile).
        final gestureBeforeFirst = await tester.startGesture(
          fromSecond,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gestureBeforeFirst.moveTo(
          tester.getCenter(find.byKey(boardDropBeforeKey(_newBoardId))),
        );
        await tester.pump();
        await gestureBeforeFirst.up();
        await _frames(tester);

        verify(
          () => harness.boardsService.reorderBoards(
            ownerId: _user.id,
            boardId: const UniqueId.fromTrustedString(_oldBoardId),
            targetIndex: 0,
          ),
        ).called(1);

        // Tapping Today tile opens /boards/today.
        await tester.tap(todayTile);
        await _frames(tester);
        expect(find.text('opened:today'), findsOneWidget);
      },
    );

    testWidgets(
      '0 пользовательских досок при включённой «Сегодня» показывает плитку '
      '«Сегодня», кнопку + и блок создания первой доски',
      (tester) async {
        final harness = _BoardsHarness(initialShowTodayBoard: true);
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.showBoards(tester, const []);

        expect(
          find.byKey(const ValueKey<String>('today-board-tile')),
          findsOneWidget,
        );
        expect(find.byTooltip('Создать доску'), findsOneWidget);
        expect(find.text('У вас пока нет досок'), findsOneWidget);
        expect(find.text('Создайте первую доску'), findsOneWidget);
      },
    );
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

Finder _boardMenuButton(String boardId) {
  return find.descendant(
    of: find.byKey(ValueKey<String>(boardId)),
    matching: find.byTooltip('Действия с доской'),
  );
}

Future<void> _openBoardMenuAction(
  WidgetTester tester,
  String boardId,
  String itemLabel,
) async {
  await tester.tap(_boardMenuButton(boardId));
  await _frames(tester);
  await tester.tap(find.text(itemLabel));
  await _frames(tester);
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
  double position = 1024,
}) {
  return Board(
    id: UniqueId.fromTrustedString(id),
    ownerId: _user.id,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    position: Position.fromTrustedDouble(position),
    createdAt: createdAt,
  );
}

final class _BoardsHarness {
  new({AuthState? auth, bool initialShowTodayBoard = false}) {
    authService = _MockAuthService();
    when(() => authService.sessionChanges)
        .thenAnswer((_) => const Stream<SessionChange>.empty());
    boardsService = _MockBoardsService();
    boardDetailService = _MockBoardDetailService();
    preferencesService = _MockUserPreferencesService();
    boards = StreamController<Either<KanbanFailure, List<Board>>>.broadcast();
    preferences =
        StreamController<Either<SettingsFailure, UserPreferences>>.broadcast(
          onListen: () {
            preferences.add(
              Right(UserPreferences(showTodayBoard: initialShowTodayBoard)),
            );
          },
        );
    when(() => boardsService.watchBoards(any()))
        .thenAnswer((_) => boards.stream);
    when(() => preferencesService.watchPreferences(any()))
        .thenAnswer((_) => preferences.stream);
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
          path: '/boards/today',
          builder: (_, _) => const Scaffold(body: Text('opened:today')),
        ),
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
  late final _MockUserPreferencesService preferencesService;
  late final StreamController<Either<KanbanFailure, List<Board>>> boards;
  late final StreamController<Either<SettingsFailure, UserPreferences>>
  preferences;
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
          RepositoryProvider<UserPreferencesService>.value(
            value: preferencesService,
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

  Future<void> showTodayBoard(
    WidgetTester tester, {
    required bool enabled,
  }) async {
    preferences.add(Right(UserPreferences(showTodayBoard: enabled)));
    await tester.pump();
  }

  Future<void> dispose() async {
    router.dispose();
    await authBloc.close();
    await boards.close();
    await preferences.close();
  }
}

final class _MockAuthService extends Mock implements AuthService;

final class _MockBoardsService extends Mock implements BoardsService;

final class _MockBoardDetailService extends Mock implements BoardDetailService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;
