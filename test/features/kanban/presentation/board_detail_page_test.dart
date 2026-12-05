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
import 'package:trello_clone/features/auth/domain/email_address.dart';
import 'package:trello_clone/features/auth/domain/user.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';
import 'package:trello_clone/features/kanban/presentation/pages/board_detail_page.dart';
import 'package:trello_clone/features/kanban/presentation/pages/boards_page.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';
const _boardId = '123e4567-e89b-42d3-a456-426614174000';
const _listId = '123e4567-e89b-42d3-a456-426614174001';
const _otherListId = '123e4567-e89b-42d3-a456-426614174003';
const _cardId = '123e4567-e89b-42d3-a456-426614174002';
const _otherCardId = '123e4567-e89b-42d3-a456-426614174004';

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

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    testWidgets('не AuthAuthenticated — пустой Scaffold', (tester) async {
      final harness = _DetailHarness(auth: const AuthState.unauthenticated());
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('На доске пока нет колонок'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Scenario: Нет колонок — текст и первая колонка', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());

      expect(find.text('Работа'), findsOneWidget);
      expect(find.text('На доске пока нет колонок'), findsOneWidget);
      expect(find.text('Добавьте первую колонку'), findsOneWidget);
      expect(find.text('Добавить колонку'), findsNothing);
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        const Color(0xFF0079BF),
      );
    });

    testWidgets('колонки и карточки в порядке потока, со Scrollbar', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _populated());

      expect(
        tester.getTopLeft(find.text('Сделать')).dx,
        lessThan(tester.getTopLeft(find.text('В работе')).dx),
      );
      expect(
        tester.getTopLeft(find.text('Позвонить')).dy,
        lessThan(tester.getTopLeft(find.text('Написать')).dy),
      );
      expect(find.text('Добавить карточку'), findsNWidgets(2));
      expect(find.text('Добавить колонку'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Добавить колонку')).dx,
        greaterThan(tester.getTopLeft(find.text('В работе')).dx),
      );

      final bars = tester
          .widgetList<Scrollbar>(find.byType(Scrollbar))
          .toList();
      expect(bars, hasLength(3));
      expect(bars.map((bar) => bar.controller), everyElement(isNotNull));
      expect(bars.map((bar) => bar.controller).toSet(), hasLength(bars.length));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('databaseFailure загрузки показывается на экране', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      harness.details.add(
        const Left<KanbanFailure, BoardDetail>(KanbanFailure.databaseFailure()),
      );
      await tester.pump();

      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      expect(find.text('На доске пока нет колонок'), findsNothing);
    });

    testWidgets('кнопка «К доскам» открывает /boards', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());

      await tester.tap(find.byTooltip('К доскам'));
      await _frames(tester);

      expect(find.byType(BoardsPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(BoardsPage))).uri.path,
        '/boards',
      );
    });

    testWidgets('boardNotFound из watchBoard один раз открывает /boards', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      harness.details.add(
        const Left<KanbanFailure, BoardDetail>(KanbanFailure.boardNotFound()),
      );
      harness.details.add(
        const Left<KanbanFailure, BoardDetail>(KanbanFailure.boardNotFound()),
      );
      await _frames(tester);

      expect(find.byType(BoardDetailPage), findsNothing);
      expect(find.byType(BoardsPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(BoardsPage))).uri.path,
        '/boards',
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    testWidgets('диалог «Новая колонка»: Enter создаёт, без maxLength', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      when(
        () => harness.detailService.createList(
          ownerId: _user.id,
          boardId: _board(),
          title: 'Сделать',
        ),
      ).thenAnswer((_) async {
        harness.details.add(
          Right(
            _detail(
              lists: [
                BoardListWithCards(
                  list: _column(id: _listId, title: 'Сделать', position: 1024),
                  cards: const [],
                ),
              ],
            ),
          ),
        );
        return Right(_column(id: _listId, title: 'Сделать', position: 1024));
      });
      await harness.pump(tester);
      await harness.show(tester, _detail());
      await tester.tap(find.text('Добавьте первую колонку'));
      await _frames(tester);

      expect(find.text('Новая колонка'), findsOneWidget);
      expect(
        tester.widget<TextField>(fieldLabeled('Название')).autofocus,
        isTrue,
      );
      _expectNoMaxLength(tester);

      await tester.enterText(fieldLabeled('Название'), 'Сделать');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _frames(tester);

      expect(find.text('Новая колонка'), findsNothing);
      expect(find.text('Сделать'), findsOneWidget);
      expect(find.text('На доске пока нет колонок'), findsNothing);
    });

    testWidgets('Escape закрывает «Новая колонка» без сохранения', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());
      await tester.tap(find.text('Добавьте первую колонку'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Сделать');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      expect(find.text('Новая колонка'), findsNothing);
      verifyNever(
        () => harness.detailService.createList(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          title: any(named: 'title'),
        ),
      );
    });

    testWidgets('«Создать» и Enter игнорируются, пока колонка создаётся', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      final gate = Completer<Either<KanbanFailure, BoardList>>();
      when(
        () => harness.detailService.createList(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.show(tester, _detail());
      await tester.tap(find.text('Добавьте первую колонку'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Сделать');
      await tester.tap(_dialogSubmit());
      await tester.pump();

      expect(_dialogButton(tester).onPressed, isNull);
      await tester.tap(_dialogSubmit(), warnIfMissed: false);
      await tester.showKeyboard(fieldLabeled('Название'));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      verify(
        () => harness.detailService.createList(
          ownerId: _user.id,
          boardId: _board(),
          title: 'Сделать',
        ),
      ).called(1);

      gate.complete(const Left(KanbanFailure.titleTooLong()));
      await tester.pump();
      expect(
        find.text('Название не может быть длиннее 100 символов'),
        findsOneWidget,
      );
      expect(find.text('Новая колонка'), findsOneWidget);
    });

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.boardNotFound(): 'Доска не найдена',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('«Новая колонка» показывает: ${entry.value}', (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.createList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.show(tester, _detail());
        await tester.tap(find.text('Добавьте первую колонку'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Сделать');
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Новая колонка'), findsOneWidget);
        _expectNoMaxLength(tester);
        expect(find.byType(BoardDetailPage), findsOneWidget);
      });
    }

    testWidgets(
      'после отмены «Новая колонка» с ошибкой повторное открытие без старой '
      'ошибки',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.createList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await tester.tap(find.text('Добавьте первую колонку'));
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        await tester.tap(find.text('Добавьте первую колонку'));
        await _frames(tester);
        expect(find.text('Новая колонка'), findsOneWidget);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    testWidgets(
      'диалог «Новая карточка»: описание многострочное, без maxLength',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.createCard(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
            title: 'Позвонить',
            description: 'первая\nвторая',
          ),
        ).thenAnswer((_) async {
          harness.details.add(Right(_withCard(description: 'первая\nвторая')));
          return Right(
            _card(title: 'Позвонить', description: 'первая\nвторая'),
          );
        });
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());
        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);

        final title = tester.widget<TextField>(fieldLabeled('Название'));
        final description = tester.widget<TextField>(fieldLabeled('Описание'));
        expect(title.autofocus, isTrue);
        expect(title.maxLength, isNull);
        expect(description.maxLength, isNull);
        expect(description.keyboardType, TextInputType.multiline);
        expect(description.minLines, 3);
        expect(description.maxLines, 5);
        expect(description.textInputAction, TextInputAction.newline);

        await tester.enterText(fieldLabeled('Название'), 'Позвонить');
        await tester.showKeyboard(fieldLabeled('Описание'));
        await tester.testTextInput.receiveAction(TextInputAction.newline);
        await tester.pump();
        verifyNever(
          () => harness.detailService.createCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        );

        await tester.enterText(fieldLabeled('Описание'), 'первая\nвторая');
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Новая карточка'), findsNothing);
        expect(find.text('Позвонить'), findsOneWidget);
      },
    );

    testWidgets('пустое описание сохраняется как пустая строка', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      when(
        () => harness.detailService.createCard(
          ownerId: _user.id,
          boardId: _board(),
          listId: const UniqueId.fromTrustedString(_listId),
          title: 'Позвонить',
          description: '',
        ),
      ).thenAnswer((_) async => Right(_card(title: 'Позвонить')));
      await harness.pump(tester);
      await harness.show(tester, _oneColumn());
      await tester.tap(find.text('Добавить карточку'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Позвонить');
      await tester.tap(_dialogSubmit());
      await tester.pump();

      verify(
        () => harness.detailService.createCard(
          ownerId: _user.id,
          boardId: _board(),
          listId: const UniqueId.fromTrustedString(_listId),
          title: 'Позвонить',
          description: '',
        ),
      ).called(1);
    });

    testWidgets('Escape закрывает «Новая карточка» без сохранения', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _oneColumn());
      await tester.tap(find.text('Добавить карточку'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Позвонить');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      expect(find.text('Новая карточка'), findsNothing);
      verifyNever(
        () => harness.detailService.createCard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          listId: any(named: 'listId'),
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      );
    });

    testWidgets('«Создать» игнорируется, пока карточка создаётся', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      final gate = Completer<Either<KanbanFailure, KanbanCard>>();
      when(
        () => harness.detailService.createCard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          listId: any(named: 'listId'),
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) => gate.future);
      await harness.pump(tester);
      await harness.show(tester, _oneColumn());
      await tester.tap(find.text('Добавить карточку'));
      await _frames(tester);
      await tester.enterText(fieldLabeled('Название'), 'Позвонить');
      await tester.tap(_dialogSubmit());
      await tester.pump();

      expect(_dialogButton(tester).onPressed, isNull);
      await tester.tap(_dialogSubmit(), warnIfMissed: false);
      await tester.pump();

      verify(
        () => harness.detailService.createCard(
          ownerId: _user.id,
          boardId: _board(),
          listId: const UniqueId.fromTrustedString(_listId),
          title: 'Позвонить',
          description: '',
        ),
      ).called(1);

      gate.complete(const Left(KanbanFailure.listNotFound()));
      await tester.pump();
      expect(find.text('Колонка не найдена'), findsOneWidget);
      expect(find.text('Новая карточка'), findsOneWidget);
      expect(find.byType(BoardDetailPage), findsOneWidget);
    });

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.descriptionTooLong():
          'Описание не может быть длиннее 2000 символов',
      const KanbanFailure.listNotFound(): 'Колонка не найдена',
      const KanbanFailure.boardNotFound(): 'Доска не найдена',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('«Новая карточка» показывает: ${entry.value}', (
        tester,
      ) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.createCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());
        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Позвонить');
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Новая карточка'), findsOneWidget);
        _expectNoMaxLength(tester);
        expect(find.byType(BoardDetailPage), findsOneWidget);
      });
    }

    testWidgets(
      'после отмены «Новая карточка» с ошибкой повторное открытие без старой '
      'ошибки',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.createCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);
        expect(find.text('Новая карточка'), findsOneWidget);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    testWidgets('Scenario: Успешное переименование — действие в AppBar, '
        'предзаполнение, Enter, без maxLength', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      when(
        () => harness.boardsService.renameBoard(
          ownerId: _user.id,
          boardId: _board(),
          title: 'Дом',
        ),
      ).thenAnswer((_) async {
        harness.details.add(Right(_detail(title: 'Дом')));
        return const Right(unit);
      });
      await harness.pump(tester);
      await harness.show(tester, _detail());

      await tester.tap(find.byTooltip('Переименовать доску'));
      await _frames(tester);

      expect(find.text('Переименовать доску'), findsOneWidget);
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
          boardId: _board(),
          title: 'Дом',
        ),
      ).called(1);
    });

    testWidgets(
      'AppBar: Escape закрывает «Переименовать доску» без сохранения',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await tester.tap(find.byTooltip('Переименовать доску'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Другое');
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
      },
    );

    testWidgets(
      'AppBar: «Сохранить» и Enter игнорируются, пока доска переименовывается',
      (tester) async {
        final harness = _DetailHarness();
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
        await harness.show(tester, _detail());

        await tester.tap(find.byTooltip('Переименовать доску'));
        await _frames(tester);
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
            boardId: _board(),
            title: 'Дом',
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.emptyTitle()));
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);
        expect(find.text('Переименовать доску'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        await tester.tap(find.byTooltip('Переименовать доску'));
        await _frames(tester);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    testWidgets('Scenario: Отмена — действие в AppBar, точный текст, '
        'Отмена и Escape не удаляют доску', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());

      await tester.tap(find.byTooltip('Удалить доску'));
      await _frames(tester);

      expect(find.text('Удалить доску?'), findsOneWidget);
      expect(
        find.text(
          'Доска и все её колонки и карточки будут удалены без возможности '
          'восстановления.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Отмена'));
      await _frames(tester);
      expect(find.text('Удалить доску?'), findsNothing);
      expect(find.byType(BoardDetailPage), findsOneWidget);

      await tester.tap(find.byTooltip('Удалить доску'));
      await _frames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(find.text('Удалить доску?'), findsNothing);
      expect(find.byType(BoardDetailPage), findsOneWidget);

      verifyNever(
        () => harness.boardsService.deleteBoard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
        ),
      );
    });

    testWidgets(
      'Scenario: Подтверждение — удаление открытой доски возвращает на /boards '
      'без зависшего диалога',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.deleteBoard(
            ownerId: _user.id,
            boardId: _board(),
          ),
        ).thenAnswer((_) async => const Right(unit));
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await tester.tap(find.byTooltip('Удалить доску'));
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Удалить доску?'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(BoardDetailPage), findsNothing);
        expect(find.byType(BoardsPage), findsOneWidget);
        expect(
          GoRouterState.of(tester.element(find.byType(BoardsPage))).uri.path,
          '/boards',
        );
      },
    );

    testWidgets(
      'watchBoard boardNotFound закрывает открытый диалог перед уходом на '
      '/boards',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await tester.tap(find.byTooltip('Переименовать доску'));
        await _frames(tester);
        expect(find.text('Переименовать доску'), findsOneWidget);

        harness.details.add(
          const Left<KanbanFailure, BoardDetail>(KanbanFailure.boardNotFound()),
        );
        await _frames(tester);

        expect(find.text('Переименовать доску'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(BoardsPage), findsOneWidget);
      },
    );

    testWidgets(
      'AppBar: «Удалить» блокируется с индикатором и показывает ошибку без '
      'ухода на /boards',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.boardsService.deleteBoard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await tester.tap(find.byTooltip('Удалить доску'));
        await _frames(tester);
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
            boardId: _board(),
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.databaseFailure()));
        await tester.pump();

        expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
        expect(find.text('Удалить доску?'), findsOneWidget);
        expect(find.byType(BoardDetailPage), findsOneWidget);
      },
    );
  });

  group('openspec/specs/kanban/lists.md — Requirement: Переименование', () {
    testWidgets(
      'Scenario: Успешное переименование — меню колонки, предзаполнение, '
      'Enter, без maxLength',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.renameList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
            title: 'В работе',
          ),
        ).thenAnswer((_) async {
          harness.details.add(
            Right(
              _detail(
                lists: [
                  BoardListWithCards(
                    list: _column(
                      id: _listId,
                      title: 'В работе',
                      position: 1024,
                    ),
                    cards: const [],
                  ),
                ],
              ),
            ),
          );
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Переименовать');

        expect(find.text('Переименовать колонку'), findsOneWidget);
        final field = tester.widget<TextField>(fieldLabeled('Название'));
        expect(field.controller?.text, 'Сделать');
        expect(field.autofocus, isTrue);
        _expectNoMaxLength(tester);

        await tester.enterText(fieldLabeled('Название'), 'В работе');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await _frames(tester);

        expect(find.text('Переименовать колонку'), findsNothing);
        expect(find.text('В работе'), findsOneWidget);
        verify(
          () => harness.detailService.renameList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
            title: 'В работе',
          ),
        ).called(1);
      },
    );

    testWidgets('Escape закрывает «Переименовать колонку» без сохранения', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _oneColumn());

      await _openColumnMenuAction(tester, _listId, 'Переименовать');
      await tester.enterText(fieldLabeled('Название'), 'Другое');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      expect(find.text('Переименовать колонку'), findsNothing);
      verifyNever(
        () => harness.detailService.renameList(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          listId: any(named: 'listId'),
          title: any(named: 'title'),
        ),
      );
    });

    testWidgets(
      '«Сохранить» и Enter игнорируются, пока колонка переименовывается',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.detailService.renameList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Переименовать');
        await tester.enterText(fieldLabeled('Название'), 'В работе');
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
          () => harness.detailService.renameList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
            title: 'В работе',
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.listNotFound()));
        await tester.pump();
        expect(find.text('Колонка не найдена'), findsOneWidget);
        expect(find.text('Переименовать колонку'), findsOneWidget);
      },
    );

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.listNotFound(): 'Колонка не найдена',
      const KanbanFailure.boardNotFound(): 'Доска не найдена',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('«Переименовать колонку» показывает: ${entry.value}', (
        tester,
      ) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.renameList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Переименовать');
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Переименовать колонку'), findsOneWidget);
        _expectNoMaxLength(tester);
      });
    }

    testWidgets(
      'ошибка в «Переименовать колонку» очищается при повторном открытии',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.renameList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Переименовать');
        await tester.tap(_dialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        await _openColumnMenuAction(tester, _listId, 'Переименовать');
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/lists.md — Requirement: Удаление', () {
    testWidgets(
      'Scenario: Отмена — точный текст, «Отмена» и Escape оставляют колонку',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Удалить');

        expect(find.text('Удалить колонку?'), findsOneWidget);
        expect(
          find.text(
            'Колонка и все карточки внутри неё будут удалены без возможности '
            'восстановления.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        expect(find.text('Удалить колонку?'), findsNothing);

        await _openColumnMenuAction(tester, _listId, 'Удалить');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(find.text('Удалить колонку?'), findsNothing);

        verifyNever(
          () => harness.detailService.deleteList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
          ),
        );
      },
    );

    testWidgets(
      'Scenario: Подтверждение удаляет карточки — вызывает deleteList и '
      'закрывает диалог',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.deleteList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
          ),
        ).thenAnswer((_) async {
          harness.details.add(Right(_detail()));
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Удалить');
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Удалить колонку?'), findsNothing);
        expect(find.text('На доске пока нет колонок'), findsOneWidget);
        verify(
          () => harness.detailService.deleteList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
          ),
        ).called(1);
      },
    );

    testWidgets(
      '«Удалить» в «Удалить колонку?» блокируется с индикатором, показывает '
      'ошибку и очищает её',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.detailService.deleteList(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.show(tester, _oneColumn());

        await _openColumnMenuAction(tester, _listId, 'Удалить');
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
          () => harness.detailService.deleteList(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.databaseFailure()));
        await tester.pump();
        expect(find.text('Не удалось сохранить изменения'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        await _openColumnMenuAction(tester, _listId, 'Удалить');
        expect(find.text('Не удалось сохранить изменения'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Редактирование', () {
    testWidgets(
      'превью описания: отсутствует при пустом описании, при непустом '
      'maxLines == 2 и TextOverflow.ellipsis',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        final emptyCardTexts = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(const ValueKey<String>(_cardId)),
                matching: find.byType(Text),
              ),
            )
            .toList();
        expect(emptyCardTexts, hasLength(1));
        expect(emptyCardTexts.single.data, 'Позвонить');

        await harness.show(
          tester,
          _withCard(description: 'Первая строка\nВторая строка\nТретья строка'),
        );

        final preview = tester.widget<Text>(
          find.text('Первая строка\nВторая строка\nТретья строка'),
        );
        expect(preview.maxLines, 2);
        expect(preview.overflow, TextOverflow.ellipsis);
      },
    );

    testWidgets(
      'Scenario: Успешное сохранение — Dialog «Редактировать карточку», '
      'предзаполнение, Enter в описании не отправляет, без maxLength',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.updateCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: 'Позвонить клиенту',
            description: 'До пятницы',
          ),
        ).thenAnswer((_) async {
          harness.details.add(
            Right(
              _detail(
                lists: [
                  BoardListWithCards(
                    list: _column(
                      id: _listId,
                      title: 'Сделать',
                      position: 1024,
                    ),
                    cards: [
                      _card(
                        title: 'Позвонить клиенту',
                        description: 'До пятницы',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: 'Исходное описание'));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Редактировать карточку'), findsOneWidget);
        expect(find.text('Удалить'), findsOneWidget);
        expect(find.text('Отмена'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Сохранить'), findsOneWidget);

        final title = tester.widget<TextField>(fieldLabeled('Название'));
        final description = tester.widget<TextField>(fieldLabeled('Описание'));
        expect(title.controller?.text, 'Позвонить');
        expect(description.controller?.text, 'Исходное описание');
        expect(title.maxLength, isNull);
        expect(description.maxLength, isNull);
        expect(description.keyboardType, TextInputType.multiline);
        expect(description.textInputAction, TextInputAction.newline);

        await tester.showKeyboard(fieldLabeled('Описание'));
        await tester.testTextInput.receiveAction(TextInputAction.newline);
        await tester.pump();
        verifyNever(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        );

        await tester.enterText(fieldLabeled('Название'), 'Позвонить клиенту');
        await tester.enterText(fieldLabeled('Описание'), 'До пятницы');
        await tester.tap(_editDialogSubmit());
        await _frames(tester);

        expect(find.text('Редактировать карточку'), findsNothing);
        expect(find.text('Позвонить клиенту'), findsOneWidget);
        expect(find.text('До пятницы'), findsOneWidget);
        verify(
          () => harness.detailService.updateCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: 'Позвонить клиенту',
            description: 'До пятницы',
          ),
        ).called(1);
      },
    );

    testWidgets(
      'Отмена и Escape закрывают «Редактировать карточку» без сохранения',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: 'Старое'));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Изменено');
        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        expect(find.text('Редактировать карточку'), findsNothing);
        expect(find.text('Позвонить'), findsOneWidget);

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Ещё раз');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);

        expect(find.text('Редактировать карточку'), findsNothing);
        expect(find.text('Позвонить'), findsOneWidget);
        verifyNever(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        );
      },
    );

    testWidgets(
      '«Сохранить» и «Удалить» блокируются во время сохранения карточки',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Новое');
        await tester.tap(_editDialogSubmit());
        await tester.pump();

        expect(
          tester.widget<FilledButton>(_editDialogSubmit()).onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Удалить'))
              .onPressed,
          isNull,
        );
        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );

        await tester.tap(_editDialogSubmit(), warnIfMissed: false);
        await tester.pump();
        verify(
          () => harness.detailService.updateCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: 'Новое',
            description: '',
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.emptyTitle()));
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);
        expect(find.text('Редактировать карточку'), findsOneWidget);
      },
    );

    for (final entry in <KanbanFailure, String>{
      const KanbanFailure.emptyTitle(): 'Название не может быть пустым',
      const KanbanFailure.titleTooLong():
          'Название не может быть длиннее 100 символов',
      const KanbanFailure.descriptionTooLong():
          'Описание не может быть длиннее 2000 символов',
      const KanbanFailure.cardNotFound(): 'Карточка не найдена',
      const KanbanFailure.boardNotFound(): 'Доска не найдена',
      const KanbanFailure.databaseFailure(): 'Не удалось сохранить изменения',
    }.entries) {
      testWidgets('«Редактировать карточку» показывает: ${entry.value}', (
        tester,
      ) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(_editDialogSubmit());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Редактировать карточку'), findsOneWidget);
        _expectNoMaxLength(tester);
      });
    }

    testWidgets(
      'ошибка в «Редактировать карточку» очищается при повторном открытии',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(_editDialogSubmit());
        await tester.pump();
        expect(find.text('Название не может быть пустым'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Удаление', () {
    testWidgets(
      'Scenario: Отмена — вложенный AlertDialog «Удалить карточку?», точный '
      'текст, Отмена и Escape оставляют Dialog редактирования открытым',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: 'Заметка'));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
        await _frames(tester);

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Удалить карточку?'), findsOneWidget);
        expect(
          find.text('Карточка будет удалена без возможности восстановления.'),
          findsOneWidget,
        );

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Отмена'),
          ),
        );
        await _frames(tester);

        expect(find.text('Удалить карточку?'), findsNothing);
        expect(find.text('Редактировать карточку'), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
        await _frames(tester);
        expect(find.text('Удалить карточку?'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);

        expect(find.text('Удалить карточку?'), findsNothing);
        expect(find.text('Редактировать карточку'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
        expect(find.text('Редактировать карточку'), findsNothing);
        expect(find.text('Позвонить'), findsOneWidget);

        verifyNever(
          () => harness.detailService.deleteCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
          ),
        );
      },
    );

    testWidgets(
      'Scenario: Подтверждение — закрывает оба диалога (подтверждение и '
      'редактирование)',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.deleteCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
          ),
        ).thenAnswer((_) async {
          harness.details.add(Right(_oneColumn()));
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: 'Заметка'));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Удалить карточку?'), findsNothing);
        expect(find.text('Редактировать карточку'), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('Позвонить'), findsNothing);
        verify(
          () => harness.detailService.deleteCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
          ),
        ).called(1);
      },
    );

    testWidgets(
      '«Удалить» в «Удалить карточку?» блокируется с индикатором, ошибка '
      'остаётся в подтверждении и очищается при повторном открытии',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(
          () => harness.detailService.deleteCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
          ),
        ).thenAnswer((_) => gate.future);
        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
        await _frames(tester);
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
          () => harness.detailService.deleteCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
          ),
        ).called(1);

        gate.complete(const Left(KanbanFailure.cardNotFound()));
        await tester.pump();
        expect(find.text('Карточка не найдена'), findsOneWidget);
        expect(find.text('Удалить карточку?'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Отмена'),
          ),
        );
        await _frames(tester);
        expect(find.text('Редактировать карточку'), findsOneWidget);
        expect(find.text('Карточка не найдена'), findsNothing);

        await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
        await _frames(tester);
        expect(find.text('Удалить карточку?'), findsOneWidget);
        expect(find.text('Карточка не найдена'), findsNothing);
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

Finder _columnMenuButton(String listId) {
  return find.descendant(
    of: find.byKey(ValueKey<String>(listId)),
    matching: find.byTooltip('Действия с колонкой'),
  );
}

Future<void> _openColumnMenuAction(
  WidgetTester tester,
  String listId,
  String itemLabel,
) async {
  await tester.tap(_columnMenuButton(listId));
  await _frames(tester);
  await tester.tap(find.text(itemLabel));
  await _frames(tester);
}

Finder _editDialogSubmit() {
  return find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(FilledButton),
  );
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

UniqueId _board() => const UniqueId.fromTrustedString(_boardId);

BoardDetail _detail({
  String title = 'Работа',
  List<BoardListWithCards> lists = const [],
}) {
  return BoardDetail(
    board: Board(
      id: _board(),
      ownerId: _user.id,
      title: BoardTitle.fromTrustedString(title),
      color: BoardColor.fromTrustedString('#0079BF'),
      createdAt: DateTime.utc(2026, 12, 5, 12),
    ),
    lists: lists,
  );
}

BoardList _column({
  required String id,
  required String title,
  required double position,
}) {
  return BoardList(
    id: UniqueId.fromTrustedString(id),
    boardId: _board(),
    title: ListTitle.fromTrustedString(title),
    position: Position.fromTrustedDouble(position),
  );
}

KanbanCard _card({required String title, String description = ''}) {
  return KanbanCard(
    id: const UniqueId.fromTrustedString(_cardId),
    listId: const UniqueId.fromTrustedString(_listId),
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(description),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12, 1),
  );
}

BoardDetail _oneColumn() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: const [],
      ),
    ],
  );
}

BoardDetail _withCard({required String description}) {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [_card(title: 'Позвонить', description: description)],
      ),
    ],
  );
}

BoardDetail _populated() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          _card(title: 'Позвонить'),
          KanbanCard(
            id: const UniqueId.fromTrustedString(_otherCardId),
            listId: const UniqueId.fromTrustedString(_listId),
            title: CardTitle.fromTrustedString('Написать'),
            description: CardDescription.fromTrustedString(''),
            position: Position.fromTrustedDouble(2048),
            createdAt: DateTime.utc(2026, 12, 5, 12, 2),
          ),
        ],
      ),
      BoardListWithCards(
        list: _column(id: _otherListId, title: 'В работе', position: 2048),
        cards: const [],
      ),
    ],
  );
}

final class _DetailHarness {
  new({AuthState? auth}) {
    authService = _MockAuthService();
    boardsService = _MockBoardsService();
    detailService = _MockBoardDetailService();
    details = StreamController<Either<KanbanFailure, BoardDetail>>.broadcast();
    when(() => boardsService.watchBoards(any())).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
    );
    when(
      () => detailService.watchBoard(
        ownerId: any(named: 'ownerId'),
        boardId: any(named: 'boardId'),
      ),
    ).thenAnswer((_) => details.stream);
    authBloc = AuthBloc(authService);
    final state = auth ?? AuthState.authenticated(_user);
    if (state is! AuthUnknown) {
      authBloc.emit(state);
    }
    router = GoRouter(
      initialLocation: '/boards/$_boardId',
      overridePlatformDefaultLocation: true,
      routes: [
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

  late final _MockAuthService authService;
  late final _MockBoardsService boardsService;
  late final _MockBoardDetailService detailService;
  late final StreamController<Either<KanbanFailure, BoardDetail>> details;
  late final AuthBloc authBloc;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: authService),
          RepositoryProvider<BoardsService>.value(value: boardsService),
          RepositoryProvider<BoardDetailService>.value(value: detailService),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> show(WidgetTester tester, BoardDetail detail) async {
    details.add(Right(detail));
    await tester.pump();
  }

  Future<void> dispose() async {
    router.dispose();
    await authBloc.close();
    await details.close();
  }
}

final class _MockAuthService extends Mock implements AuthService;

final class _MockBoardsService extends Mock implements BoardsService;

final class _MockBoardDetailService extends Mock implements BoardDetailService;
