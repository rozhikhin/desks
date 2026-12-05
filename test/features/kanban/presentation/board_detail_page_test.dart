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

UniqueId _board() => const UniqueId.fromTrustedString(_boardId);

BoardDetail _detail({List<BoardListWithCards> lists = const []}) {
  return BoardDetail(
    board: Board(
      id: _board(),
      ownerId: _user.id,
      title: BoardTitle.fromTrustedString('Работа'),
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
