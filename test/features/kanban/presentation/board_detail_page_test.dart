import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/pages/board_detail_page.dart';
import 'package:desks/features/kanban/presentation/pages/boards_page.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_section.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';
const _boardId = '123e4567-e89b-42d3-a456-426614174000';
const _listId = '123e4567-e89b-42d3-a456-426614174001';
const _otherListId = '123e4567-e89b-42d3-a456-426614174003';
const _cardId = '123e4567-e89b-42d3-a456-426614174002';
const _otherCardId = '123e4567-e89b-42d3-a456-426614174004';
const _thirdListId = '123e4567-e89b-42d3-a456-426614174005';
const _thirdCardId = '123e4567-e89b-42d3-a456-426614174006';
const _cardXId = '123e4567-e89b-42d3-a456-426614174007';
const _cardYId = '123e4567-e89b-42d3-a456-426614174008';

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
    registerFallbackValue(0);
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

    testWidgets('databaseFailure при уже открытой доске оставляет колонки '
        'и показывает текст ошибки', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _populated());

      harness.details.add(
        const Left<KanbanFailure, BoardDetail>(KanbanFailure.databaseFailure()),
      );
      await tester.pump();

      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      expect(find.text('Сделать'), findsOneWidget);
      expect(find.text('В работе'), findsOneWidget);
    });

    testWidgets('исчезнувшая колонка снимает её вертикальную прокрутку', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _populated());
      expect(find.text('В работе'), findsOneWidget);

      await harness.show(
        tester,
        _detail(
          lists: [
            BoardListWithCards(
              list: _column(id: _listId, title: 'Сделать', position: 1024),
              cards: const [],
            ),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('В работе'), findsNothing);
      expect(find.text('Сделать'), findsOneWidget);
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
        await tester.tap(_editDialogSubmit());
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
      await tester.tap(_editDialogSubmit());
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
      await tester.tap(_editDialogSubmit());
      await tester.pump();

      expect(_editDialogButton(tester).onPressed, isNull);
      await tester.tap(_editDialogSubmit(), warnIfMissed: false);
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
        await tester.tap(_editDialogSubmit());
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
        await tester.tap(_editDialogSubmit());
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

      await _openAppBarBoardMenuAction(tester, 'Переименовать');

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

        await _openAppBarBoardMenuAction(tester, 'Переименовать');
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

        await _openAppBarBoardMenuAction(tester, 'Переименовать');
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
        await _openAppBarBoardMenuAction(tester, 'Переименовать');
        expect(find.text('Название не может быть пустым'), findsNothing);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Изменение цвета', () {
    testWidgets(
      'Scenario: Успешная смена цвета — меню в AppBar, без «Без цвета», '
      'перекрашивает AppBar',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: _board(),
            colorHex: '#89609E',
          ),
        ).thenAnswer((_) async {
          harness.details.add(Right(_detail(colorHex: '#89609E')));
          return const Right(unit);
        });
        await harness.pump(tester);
        await harness.show(tester, _detail());

        await _openAppBarBoardMenuAction(tester, 'Изменить цвет');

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
          tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
          const Color(0xFF89609E),
        );
        verify(
          () => harness.boardsService.updateBoardColor(
            ownerId: _user.id,
            boardId: _board(),
            colorHex: '#89609E',
          ),
        ).called(1);
      },
    );

    testWidgets('AppBar: Отмена и Escape закрывают «Цвет доски» без вызова', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());

      await _openAppBarBoardMenuAction(tester, 'Изменить цвет');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Зелёный'));
      await tester.pump();
      await tester.tap(find.text('Отмена'));
      await _frames(tester);
      expect(find.text('Цвет доски'), findsNothing);

      await _openAppBarBoardMenuAction(tester, 'Изменить цвет');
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
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    testWidgets('Scenario: Отмена — действие в AppBar, точный текст, '
        'Отмена и Escape не удаляют доску', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _detail());

      await _openAppBarBoardMenuAction(tester, 'Удалить');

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

      await _openAppBarBoardMenuAction(tester, 'Удалить');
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

        await _openAppBarBoardMenuAction(tester, 'Удалить');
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

        await _openAppBarBoardMenuAction(tester, 'Переименовать');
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

        await _openAppBarBoardMenuAction(tester, 'Удалить');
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

  group(
    'openspec/specs/kanban/lists.md — Requirement: Меню и цвет колонки',
    () {
      testWidgets(
        'Scenario: Назначение цвета колонке и Scenario: Сброс цвета колонки',
        (tester) async {
          final harness = _DetailHarness();
          addTearDown(harness.dispose);
          when(
            () => harness.detailService.updateListColor(
              ownerId: _user.id,
              boardId: _board(),
              listId: const UniqueId.fromTrustedString(_listId),
              colorHex: '#D29034',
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
                        colorHex: '#D29034',
                      ),
                      cards: const [],
                    ),
                  ],
                ),
              ),
            );
            return const Right(unit);
          });
          when(
            () => harness.detailService.updateListColor(
              ownerId: _user.id,
              boardId: _board(),
              listId: const UniqueId.fromTrustedString(_listId),
              colorHex: null,
            ),
          ).thenAnswer((_) async {
            harness.details.add(Right(_oneColumn()));
            return const Right(unit);
          });

          await harness.pump(tester);
          await harness.show(tester, _oneColumn());
          expect(find.byKey(columnColorStripKey(_listId)), findsNothing);

          await _openColumnMenuAction(tester, _listId, 'Изменить цвет');
          expect(find.text('Цвет колонки'), findsOneWidget);
          expect(
            tester
                .widget<ChoiceChip>(
                  find.widgetWithText(ChoiceChip, 'Без цвета'),
                )
                .selected,
            isTrue,
          );

          await tester.tap(find.widgetWithText(ChoiceChip, 'Оранжевый'));
          await tester.pump();
          await tester.tap(_dialogSubmit());
          await _frames(tester);

          expect(find.text('Цвет колонки'), findsNothing);
          expect(find.byKey(columnColorStripKey(_listId)), findsOneWidget);

          // Now reset color back to "Без цвета".
          await _openColumnMenuAction(tester, _listId, 'Изменить цвет');
          expect(
            tester
                .widget<ChoiceChip>(
                  find.widgetWithText(ChoiceChip, 'Оранжевый'),
                )
                .selected,
            isTrue,
          );
          await tester.tap(find.widgetWithText(ChoiceChip, 'Без цвета'));
          await tester.pump();
          await tester.tap(_dialogSubmit());
          await _frames(tester);

          expect(find.byKey(columnColorStripKey(_listId)), findsNothing);
        },
      );
    },
  );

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

  group('openspec/specs/kanban/cards.md — Requirement: Компоновка карточек в колонке', () {
    testWidgets(
      'Scenario: Одинаковая ширина и плотный вертикальный шаг — карточки на '
      'всю ширину колонки (264 px), минимальный шаг (6 px) и прижаты к верху',
      (tester) async {
        await _surface(tester, const Size(1280, 800));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(
          tester,
          _detail(
            lists: [
              BoardListWithCards(
                list: _column(id: _listId, title: 'Сделать', position: 1024),
                cards: [
                  _task(
                    id: _cardId,
                    listId: _listId,
                    title: 'А',
                    position: 1024,
                  ),
                  KanbanCard(
                    id: const UniqueId.fromTrustedString(_otherCardId),
                    listId: const UniqueId.fromTrustedString(_listId),
                    title: CardTitle.fromTrustedString(
                      'Очень длинный заголовок карточки для проверки ширины',
                    ),
                    description: CardDescription.fromTrustedString(
                      'Подробное описание задачи в две строки.',
                    ),
                    position: Position.fromTrustedDouble(2048),
                    createdAt: DateTime.utc(2026, 12, 5, 12, 2),
                  ),
                ],
              ),
            ],
          ),
        );

        final shortRect = tester.getRect(
          find.byKey(const ValueKey<String>(_cardId)),
        );
        final longRect = tester.getRect(
          find.byKey(const ValueKey<String>(_otherCardId)),
        );
        final headerRect = tester.getRect(find.byKey(columnHandleKey(_listId)));

        expect(shortRect.width, 264.0);
        expect(longRect.width, 264.0);
        expect(shortRect.width, longRect.width);
        expect(longRect.top - shortRect.bottom, 6.0);
        expect(shortRect.top - headerRect.bottom, lessThanOrEqualTo(12.0));
      },
    );
  });

  group(
    'openspec/specs/kanban/cards.md — Requirement: Меню и цвет карточки',
    () {
      testWidgets(
        'Scenario: Открытие меню без открытия диалога редактирования и '
        'пункт «Редактировать»',
        (tester) async {
          final harness = _DetailHarness();
          addTearDown(harness.dispose);
          await harness.pump(tester);
          await harness.show(tester, _withCard(description: ''));

          await tester.tap(_cardMenuButton(_cardId));
          await _frames(tester);

          expect(find.text('Редактировать карточку'), findsNothing);
          expect(find.text('Редактировать'), findsOneWidget);
          expect(find.text('Изменить цвет'), findsOneWidget);
          expect(find.text('Переместить'), findsOneWidget);
          expect(find.text('Копировать'), findsOneWidget);
          expect(find.text('Удалить'), findsOneWidget);

          await tester.tap(find.text('Редактировать'));
          await _frames(tester);
          expect(find.text('Редактировать карточку'), findsOneWidget);
        },
      );

      testWidgets(
        'Scenario: Назначение цвета карточке и Scenario: Сброс цвета карточки',
        (tester) async {
          final harness = _DetailHarness();
          addTearDown(harness.dispose);
          when(
            () => harness.detailService.updateCardColor(
              ownerId: _user.id,
              boardId: _board(),
              cardId: const UniqueId.fromTrustedString(_cardId),
              colorHex: '#B04632',
            ),
          ).thenAnswer((_) async {
            harness.details.add(
              Right(_withCard(description: '', colorHex: '#B04632')),
            );
            return const Right(unit);
          });
          when(
            () => harness.detailService.updateCardColor(
              ownerId: _user.id,
              boardId: _board(),
              cardId: const UniqueId.fromTrustedString(_cardId),
              colorHex: null,
            ),
          ).thenAnswer((_) async {
            harness.details.add(Right(_withCard(description: '')));
            return const Right(unit);
          });

          await harness.pump(tester);
          await harness.show(tester, _withCard(description: ''));
          expect(find.byKey(cardColorStripKey(_cardId)), findsNothing);

          await _openCardMenuAction(tester, _cardId, 'Изменить цвет');
          expect(find.text('Цвет карточки'), findsOneWidget);
          expect(
            tester
                .widget<ChoiceChip>(
                  find.widgetWithText(ChoiceChip, 'Без цвета'),
                )
                .selected,
            isTrue,
          );

          await tester.tap(find.widgetWithText(ChoiceChip, 'Красный'));
          await tester.pump();
          await tester.tap(_dialogSubmit());
          await _frames(tester);

          expect(find.text('Цвет карточки'), findsNothing);
          expect(find.byKey(cardColorStripKey(_cardId)), findsOneWidget);

          await _openCardMenuAction(tester, _cardId, 'Изменить цвет');
          await tester.tap(find.widgetWithText(ChoiceChip, 'Без цвета'));
          await tester.pump();
          await tester.tap(_dialogSubmit());
          await _frames(tester);

          expect(find.byKey(cardColorStripKey(_cardId)), findsNothing);
        },
      );

      testWidgets(
        'Scenario: Удаление из меню карточки — открывает «Удалить карточку?» '
        'и вызывает deleteCard',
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
          await harness.show(tester, _withCard(description: ''));

          await _openCardMenuAction(tester, _cardId, 'Удалить');
          expect(find.text('Удалить карточку?'), findsOneWidget);
          expect(find.text('Редактировать карточку'), findsNothing);

          await tester.tap(_dialogSubmit());
          await _frames(tester);

          expect(find.text('Удалить карточку?'), findsNothing);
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
        'лёгкий сдвиг мыши на кнопке меню карточки открывает меню без drag',
        (tester) async {
          final harness = _DetailHarness();
          addTearDown(harness.dispose);
          await harness.pump(tester);
          await harness.show(tester, _abcColumn());

          final buttonCenter = tester.getCenter(_cardMenuButton(_cardId));
          final gesture = await tester.startGesture(
            buttonCenter,
            kind: PointerDeviceKind.mouse,
          );
          await tester.pump();
          await gesture.moveTo(buttonCenter + const Offset(4, 3));
          await tester.pump();
          await gesture.up();
          await _frames(tester);

          expect(find.text('Редактировать'), findsOneWidget);
          expect(find.text('Изменить цвет'), findsOneWidget);
          expect(find.text('Переместить'), findsOneWidget);
          expect(find.text('Копировать'), findsOneWidget);
          expect(find.text('Удалить'), findsOneWidget);
          _verifyMoveNever(harness);
        },
      );

      testWidgets('цвет карточки вне палитры при allowReset: true '
          'сбрасывается на «Без цвета»', (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(
          () => harness.detailService.updateCardColor(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            colorHex: null,
          ),
        ).thenAnswer((_) async => const Right(unit));

        await harness.pump(tester);
        await harness.show(
          tester,
          _withCard(description: '', colorHex: '#123456'),
        );

        await _openCardMenuAction(tester, _cardId, 'Изменить цвет');
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Без цвета'))
              .selected,
          isTrue,
        );
        expect(_dialogButton(tester).onPressed, isNotNull);

        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Цвет карточки'), findsNothing);
        verify(
          () => harness.detailService.updateCardColor(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            colorHex: null,
          ),
        ).called(1);
      });
    },
  );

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

    testWidgets('Escape и «Отмена» блокируются, пока карточка сохраняется', (
      tester,
    ) async {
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
      await tester.tap(_editDialogSubmit());
      await tester.pump();

      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Отмена'))
            .onPressed,
        isNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(find.text('Редактировать карточку'), findsOneWidget);

      gate.complete(const Right(unit));
      await _frames(tester);
      expect(find.text('Редактировать карточку'), findsNothing);
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Перестановка', () {
    testWidgets('Scenario: Перенос в начало — третья колонка перед первой, '
        'targetIndex 0, индикатор во время жеста', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      _stubReorder(harness, const Right(unit));
      await harness.pump(tester);
      await harness.show(tester, _threeLists());

      final from = tester.getCenter(find.byKey(columnHandleKey(_thirdListId)));
      final to = tester.getCenter(find.byKey(columnSlotKey(0)));
      final gesture = await _hoverDrag(tester, from: from, to: to);

      expect(find.byKey(kanbanInsertionIndicatorKey), findsOneWidget);

      await gesture.up();
      await _frames(tester);

      verify(
        () => harness.detailService.reorderLists(
          ownerId: _user.id,
          boardId: _board(),
          listId: const UniqueId.fromTrustedString(_thirdListId),
          targetIndex: 0,
        ),
      ).called(1);
      _expectLeftToRight(tester, const ['Готово', 'Сделать', 'В работе']);
    });

    testWidgets(
      'Scenario: Отмена жеста — reorderLists не вызывается, порядок прежний',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _threeLists());

        final from = tester.getCenter(
          find.byKey(columnHandleKey(_thirdListId)),
        );
        final to = tester.getCenter(find.byKey(columnSlotKey(0)));
        final gesture = await _hoverDrag(tester, from: from, to: to);
        expect(find.byKey(kanbanInsertionIndicatorKey), findsOneWidget);
        await gesture.cancel();
        await _frames(tester);

        _verifyReorderNever(harness);
        _expectLeftToRight(tester, const ['Сделать', 'В работе', 'Готово']);
      },
    );

    testWidgets('Scenario: Отмена жеста или перенос на прежнее место — '
        'отпускание вне цели не вызывает reorderLists', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _threeLists());

      final from = tester.getCenter(find.byKey(columnHandleKey(_thirdListId)));
      final gesture = await _hoverDrag(
        tester,
        from: from,
        to: const Offset(240, 12),
      );
      expect(find.byKey(kanbanInsertionIndicatorKey), findsNothing);
      await gesture.up();
      await _frames(tester);

      _verifyReorderNever(harness);
      _expectLeftToRight(tester, const ['Сделать', 'В работе', 'Готово']);
    });

    testWidgets(
      'Scenario: Отмена жеста или перенос на прежнее место — '
      'индекс вставки равен исходному, индикатора нет и сервис не вызывается',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _threeLists());

        final from = tester.getCenter(find.byKey(columnHandleKey(_listId)));
        final to = tester.getCenter(find.byKey(columnSlotKey(1)));
        final gesture = await _hoverDrag(tester, from: from, to: to);
        expect(find.byKey(kanbanInsertionIndicatorKey), findsNothing);
        await gesture.up();
        await _frames(tester);

        _verifyReorderNever(harness);
        _expectLeftToRight(tester, const ['Сделать', 'В работе', 'Готово']);
      },
    );

    testWidgets('Scenario: Отказ записи — прежний порядок и '
        '«Не удалось сохранить изменения»', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      _stubReorder(harness, const Left(KanbanFailure.databaseFailure()));
      await harness.pump(tester);
      await harness.show(tester, _threeLists());

      final from = tester.getCenter(find.byKey(columnHandleKey(_thirdListId)));
      final to = tester.getCenter(find.byKey(columnSlotKey(0)));
      final gesture = await _hoverDrag(tester, from: from, to: to);
      await gesture.up();
      await _frames(tester);

      _expectLeftToRight(tester, const ['Сделать', 'В работе', 'Готово']);
      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
    });

    testWidgets(
      'автопрокрутка у края ряда колонок сдвигается и останавливается '
      'после отпускания',
      (tester) async {
        await _surface(tester, const Size(480, 800));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _wideLists());

        final scrollable = find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right,
        );
        final controller = tester.widget<Scrollable>(scrollable).controller!;
        expect(controller.position.maxScrollExtent, greaterThan(100));

        final from = tester.getCenter(find.byKey(columnHandleKey(_listId)));
        final rect = tester.getRect(scrollable);
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(Offset(rect.right - 4, rect.center.dy));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));

        expect(controller.offset, greaterThan(0));
        final settled = controller.offset;
        await gesture.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 240));
        expect(controller.offset, settled);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Перетаскивание', () {
    testWidgets('Scenario: Ниже внутри той же колонки — A между B и C, '
        'targetIndex 1 и индикатор вставки', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      _stubMove(harness, const Right(unit));
      await harness.pump(tester);
      await harness.show(tester, _abcColumn());

      final from = tester.getCenter(
        find.byKey(const ValueKey<String>(_cardId)),
      );
      final to = tester.getCenter(find.byKey(cardSlotKey(_listId, 2)));
      final gesture = await _hoverDrag(tester, from: from, to: to);
      expect(find.byKey(kanbanInsertionIndicatorKey), findsOneWidget);
      await gesture.up();
      await _frames(tester);

      verify(
        () => harness.detailService.moveCard(
          ownerId: _user.id,
          boardId: _board(),
          cardId: const UniqueId.fromTrustedString(_cardId),
          targetListId: const UniqueId.fromTrustedString(_listId),
          targetIndex: 1,
        ),
      ).called(1);
      _expectTopToBottom(tester, const ['Написать', 'Позвонить', 'Проверить']);
    });

    testWidgets(
      'перенос на нижнюю половину соседней карточки вставляет после неё',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        _stubMove(harness, const Right(unit));
        await harness.pump(tester);
        await harness.show(tester, _abcColumn());

        final from = tester.getCenter(
          find.byKey(const ValueKey<String>(_cardId)),
        );
        final secondRect = tester.getRect(
          find.byKey(const ValueKey<String>(_otherCardId)),
        );
        final thirdRect = tester.getRect(
          find.byKey(const ValueKey<String>(_thirdCardId)),
        );
        final bottomHalf = Offset(secondRect.center.dx, secondRect.bottom - 4);
        final gesture = await _hoverDrag(tester, from: from, to: bottomHalf);
        expect(find.byKey(kanbanInsertionIndicatorKey), findsOneWidget);
        final indicatorRect = tester.getRect(
          find.byKey(kanbanInsertionIndicatorKey),
        );
        expect(indicatorRect.height, 4.0);
        expect(indicatorRect.top, greaterThanOrEqualTo(secondRect.bottom));
        expect(indicatorRect.bottom, lessThanOrEqualTo(thirdRect.top));
        await gesture.up();
        await _frames(tester);

        verify(
          () => harness.detailService.moveCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetListId: const UniqueId.fromTrustedString(_listId),
            targetIndex: 1,
          ),
        ).called(1);
        _expectTopToBottom(tester, const [
          'Написать',
          'Позвонить',
          'Проверить',
        ]);
      },
    );

    testWidgets(
      'Scenario: В другую колонку — между карточками, targetIndex 1',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        _stubMove(harness, const Right(unit));
        await harness.pump(tester);
        await harness.show(tester, _twoColumnCards());

        await _dropCard(
          tester,
          fromKey: const ValueKey<String>(_cardId),
          toKey: cardSlotKey(_otherListId, 1),
        );
        await _frames(tester);

        verify(
          () => harness.detailService.moveCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetListId: const UniqueId.fromTrustedString(_otherListId),
            targetIndex: 1,
          ),
        ).called(1);
        expect(
          tester.getTopLeft(find.text('Позвонить')).dx,
          greaterThan(tester.getTopLeft(find.text('В работе')).dx),
        );
        _expectTopToBottom(tester, const ['Черновик', 'Позвонить', 'Ревью']);
      },
    );

    testWidgets('Scenario: В начало другой колонки — targetIndex 0', (
      tester,
    ) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      _stubMove(harness, const Right(unit));
      await harness.pump(tester);
      await harness.show(tester, _twoColumnCards());

      await _dropCard(
        tester,
        fromKey: const ValueKey<String>(_cardId),
        toKey: cardSlotKey(_otherListId, 0),
      );
      await _frames(tester);

      verify(
        () => harness.detailService.moveCard(
          ownerId: _user.id,
          boardId: _board(),
          cardId: const UniqueId.fromTrustedString(_cardId),
          targetListId: const UniqueId.fromTrustedString(_otherListId),
          targetIndex: 0,
        ),
      ).called(1);
      _expectTopToBottom(tester, const ['Позвонить', 'Черновик', 'Ревью']);
    });

    testWidgets(
      'Scenario: Перенос в пустую колонку — колонка целиком, targetIndex 0 '
      'и индикатор',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        _stubMove(harness, const Right(unit));
        await harness.pump(tester);
        await harness.show(tester, _cardAndEmptyColumn());

        final from = tester.getCenter(
          find.byKey(const ValueKey<String>(_cardId)),
        );
        final to = tester.getCenter(find.byKey(emptyColumnKey(_otherListId)));
        final gesture = await _hoverDrag(tester, from: from, to: to);
        expect(find.byKey(kanbanInsertionIndicatorKey), findsOneWidget);
        await gesture.up();
        await _frames(tester);

        verify(
          () => harness.detailService.moveCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetListId: const UniqueId.fromTrustedString(_otherListId),
            targetIndex: 0,
          ),
        ).called(1);
        expect(
          tester.getTopLeft(find.text('Позвонить')).dx,
          greaterThan(tester.getTopLeft(find.text('В работе')).dx),
        );
      },
    );

    testWidgets('Scenario: Отмена жеста или отпускание вне цели — '
        'отмена не вызывает moveCard', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _abcColumn());

      final from = tester.getCenter(
        find.byKey(const ValueKey<String>(_cardId)),
      );
      final to = tester.getCenter(find.byKey(cardSlotKey(_listId, 2)));
      final gesture = await _hoverDrag(tester, from: from, to: to);
      await gesture.cancel();
      await _frames(tester);

      _verifyMoveNever(harness);
      _expectTopToBottom(tester, const ['Позвонить', 'Написать', 'Проверить']);
    });

    testWidgets('Scenario: Отмена жеста или отпускание вне цели — '
        'отпускание вне цели не вызывает moveCard', (tester) async {
      await _surface(tester, const Size(1600, 1000));
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);
      await harness.show(tester, _abcColumn());

      final from = tester.getCenter(
        find.byKey(const ValueKey<String>(_cardId)),
      );
      final gesture = await _hoverDrag(
        tester,
        from: from,
        to: const Offset(240, 12),
      );
      expect(find.byKey(kanbanInsertionIndicatorKey), findsNothing);
      await gesture.up();
      await _frames(tester);

      _verifyMoveNever(harness);
      _expectTopToBottom(tester, const ['Позвонить', 'Написать', 'Проверить']);
    });

    testWidgets(
      'Scenario: Перенос на прежнее место — индикатора нет и moveCard '
      'не вызывается',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _abcColumn());

        final from = tester.getCenter(
          find.byKey(const ValueKey<String>(_cardId)),
        );
        final to = tester.getCenter(find.byKey(cardSlotKey(_listId, 1)));
        final gesture = await _hoverDrag(tester, from: from, to: to);
        expect(find.byKey(kanbanInsertionIndicatorKey), findsNothing);
        await gesture.up();
        await _frames(tester);

        _verifyMoveNever(harness);
        _expectTopToBottom(tester, const [
          'Позвонить',
          'Написать',
          'Проверить',
        ]);
      },
    );

    testWidgets(
      'Scenario: Сбой транзакции — карточка возвращается и виден текст '
      '«Не удалось сохранить изменения»',
      (tester) async {
        await _surface(tester, const Size(1600, 1000));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        _stubMove(harness, const Left(KanbanFailure.databaseFailure()));
        await harness.pump(tester);
        await harness.show(tester, _twoColumnCards());

        await _dropCard(
          tester,
          fromKey: const ValueKey<String>(_cardId),
          toKey: cardSlotKey(_otherListId, 0),
        );
        await _frames(tester);

        expect(
          tester.getTopLeft(find.text('Позвонить')).dx,
          lessThan(tester.getTopLeft(find.text('В работе')).dx),
        );
        expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      },
    );

    testWidgets(
      'автопрокрутка у края списка карточек сдвигается и останавливается '
      'после отпускания',
      (tester) async {
        await _surface(tester, const Size(900, 520));
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);
        await harness.show(tester, _tallColumn());

        final scrollable = find.descendant(
          of: find.byKey(const ValueKey<String>(_listId)),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        );
        final controller = tester.widget<Scrollable>(scrollable).controller!;
        expect(controller.position.maxScrollExtent, greaterThan(100));

        final from = tester.getCenter(
          find.byKey(const ValueKey<String>(_cardId)),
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
        final settled = controller.offset;
        await gesture.moveTo(rect.center);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 240));
        expect(controller.offset, settled);
        await gesture.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 240));
        expect(controller.offset, settled);
      },
    );

    testWidgets(
      'openspec/changes/golos-text-typography.md — BoardDetailPage AppBar '
      'title uses GolosText and contrasting foregroundColor on colored boards',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);

        await harness.pump(tester, theme: AppTheme.light());
        await harness.show(
          tester,
          BoardDetail(
            board: Board(
              id: const UniqueId.fromTrustedString(_boardId),
              ownerId: const UniqueId.fromTrustedString(_userId),
              title: BoardTitle.fromTrustedString('Синяя доска'),
              color: BoardColor.fromTrustedString('#0079BF'),
              position: Position.fromTrustedDouble(1024),
              createdAt: DateTime.utc(2026, 12, 5, 12),
            ),
            lists: const <BoardListWithCards>[],
          ),
        );

        final darkTitleStyle = DefaultTextStyle.of(
          tester.element(find.text('Синяя доска')),
        ).style;
        expect(darkTitleStyle.color, Colors.white);
        expect(darkTitleStyle.fontFamily, 'GolosText');
        expect(darkTitleStyle.fontSize, 19);
        expect(darkTitleStyle.fontWeight, FontWeight.w600);
        expect(darkTitleStyle.letterSpacing, -0.2);

        await harness.show(
          tester,
          BoardDetail(
            board: Board(
              id: const UniqueId.fromTrustedString(_boardId),
              ownerId: const UniqueId.fromTrustedString(_userId),
              title: BoardTitle.fromTrustedString('Лаймовая доска'),
              color: BoardColor.fromTrustedString('#4BBF6B'),
              position: Position.fromTrustedDouble(1024),
              createdAt: DateTime.utc(2026, 12, 5, 12),
            ),
            lists: const <BoardListWithCards>[],
          ),
        );

        final lightTitleStyle = DefaultTextStyle.of(
          tester.element(find.text('Лаймовая доска')),
        ).style;
        expect(lightTitleStyle.color, Colors.black);
        expect(lightTitleStyle.fontFamily, 'GolosText');
        expect(lightTitleStyle.fontSize, 19);
        expect(lightTitleStyle.fontWeight, FontWeight.w600);
        expect(lightTitleStyle.letterSpacing, -0.2);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Перенос карточки между досками', () {
    const targetBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174091',
    );
    const emptyBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174092',
    );
    const targetBoardListId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174093',
    );

    List<BoardWithLists> sampleTargets() => [
      BoardWithLists(
        board: _detail().board,
        lists: [_column(id: _listId, title: 'Сделать', position: 1024)],
      ),
      BoardWithLists(
        board: Board(
          id: targetBoardId,
          ownerId: _user.id,
          title: BoardTitle.fromTrustedString('Личное'),
          color: BoardColor.fromTrustedString('#519839'),
          position: Position.fromTrustedDouble(2048),
          createdAt: DateTime.utc(2026, 12, 5, 13),
        ),
        lists: [
          BoardList(
            id: targetBoardListId,
            boardId: targetBoardId,
            title: ListTitle.fromTrustedString('План'),
            position: Position.fromTrustedDouble(1024),
          ),
        ],
      ),
      BoardWithLists(
        board: Board(
          id: emptyBoardId,
          ownerId: _user.id,
          title: BoardTitle.fromTrustedString('Пустая'),
          color: BoardColor.fromTrustedString('#D29034'),
          position: Position.fromTrustedDouble(3072),
          createdAt: DateTime.utc(2026, 12, 5, 14),
        ),
        lists: const <BoardList>[],
      ),
    ];

    testWidgets(
      'Scenario: Текущая колонка или доска без колонок при переносе — '
      'кнопка «Переместить» неактивна, для пустой доски видна подсказка',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(() => harness.detailService.listBoardsWithLists(_user.id))
            .thenAnswer((_) async => Right(sampleTargets()));

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await _openCardMenuAction(tester, _cardId, 'Переместить');
        expect(find.text('Переместить карточку'), findsOneWidget);
        expect(_dialogButton(tester).onPressed, isNull);

        await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
        await _frames(tester);
        await tester.tap(find.text('Пустая').last);
        await _frames(tester);

        expect(find.text('На выбранной доске нет колонок'), findsOneWidget);
        expect(_dialogButton(tester).onPressed, isNull);

        // Escape в покое закрывает диалог без вызова moveCardToBoard
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(find.text('Переместить карточку'), findsNothing);
        verifyNever(
          () => harness.detailService.moveCardToBoard(
            ownerId: any(named: 'ownerId'),
            sourceBoardId: any(named: 'sourceBoardId'),
            cardId: any(named: 'cardId'),
            targetBoardId: any(named: 'targetBoardId'),
            targetListId: any(named: 'targetListId'),
          ),
        );
      },
    );

    testWidgets(
      'Scenario: Перенос карточки на другую доску — блокировка во время '
      'отправки, PopScope и вызов moveCardToBoard',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        final gate = Completer<Either<KanbanFailure, Unit>>();
        when(() => harness.detailService.listBoardsWithLists(_user.id))
            .thenAnswer((_) async => Right(sampleTargets()));
        when(
          () => harness.detailService.moveCardToBoard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: targetBoardId,
            targetListId: targetBoardListId,
          ),
        ).thenAnswer((_) => gate.future);

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await _openCardMenuAction(tester, _cardId, 'Переместить');
        await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
        await _frames(tester);
        await tester.tap(find.text('Личное').last);
        await _frames(tester);

        expect(_dialogButton(tester).onPressed, isNotNull);
        await tester.tap(_dialogSubmit());
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(_dialogButton(tester).onPressed, isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.text('Переместить карточку'), findsOneWidget);

        gate.complete(const Right(unit));
        await _frames(tester);
        expect(find.text('Переместить карточку'), findsNothing);
        verify(
          () => harness.detailService.moveCardToBoard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: targetBoardId,
            targetListId: targetBoardListId,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'ошибки moveCardToBoard отображаются 1-в-1 в диалоге переноса',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(() => harness.detailService.listBoardsWithLists(_user.id))
            .thenAnswer((_) async => Right(sampleTargets()));
        when(
          () => harness.detailService.moveCardToBoard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: targetBoardId,
            targetListId: targetBoardListId,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await _openCardMenuAction(tester, _cardId, 'Переместить');
        await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
        await _frames(tester);
        await tester.tap(find.text('Личное').last);
        await _frames(tester);
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Колонка не найдена'), findsOneWidget);
        expect(find.text('Переместить карточку'), findsOneWidget);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Копирование карточки', () {
    const targetBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174091',
    );
    const emptyBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174092',
    );
    const targetBoardListId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174093',
    );

    List<BoardWithLists> sampleTargets() => [
      BoardWithLists(
        board: _detail().board,
        lists: [_column(id: _listId, title: 'Сделать', position: 1024)],
      ),
      BoardWithLists(
        board: Board(
          id: targetBoardId,
          ownerId: _user.id,
          title: BoardTitle.fromTrustedString('Архив'),
          color: BoardColor.fromTrustedString('#519839'),
          position: Position.fromTrustedDouble(2048),
          createdAt: DateTime.utc(2026, 12, 5, 13),
        ),
        lists: [
          BoardList(
            id: targetBoardListId,
            boardId: targetBoardId,
            title: ListTitle.fromTrustedString('Готово'),
            position: Position.fromTrustedDouble(1024),
          ),
        ],
      ),
      BoardWithLists(
        board: Board(
          id: emptyBoardId,
          ownerId: _user.id,
          title: BoardTitle.fromTrustedString('Пустая'),
          color: BoardColor.fromTrustedString('#D29034'),
          position: Position.fromTrustedDouble(3072),
          createdAt: DateTime.utc(2026, 12, 5, 14),
        ),
        lists: const <BoardList>[],
      ),
    ];

    testWidgets(
      'Scenario: Копирование карточки в ту же колонку — кнопка «Копировать» '
      'сразу активна и вызывает copyCard для текущей колонки',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(() => harness.detailService.listBoardsWithLists(_user.id))
            .thenAnswer((_) async => Right(sampleTargets()));
        when(
          () => harness.detailService.copyCard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: _board(),
            targetListId: const UniqueId.fromTrustedString(_listId),
          ),
        ).thenAnswer((_) async => Right(_card(title: 'Позвонить')));

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await _openCardMenuAction(tester, _cardId, 'Копировать');
        expect(find.text('Копировать карточку'), findsOneWidget);
        expect(_dialogButton(tester).onPressed, isNotNull);

        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Копировать карточку'), findsNothing);
        verify(
          () => harness.detailService.copyCard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: _board(),
            targetListId: const UniqueId.fromTrustedString(_listId),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'Scenario: Копирование карточки на другую доску и блокировка при '
      'отсутствии колонок',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        when(() => harness.detailService.listBoardsWithLists(_user.id))
            .thenAnswer((_) async => Right(sampleTargets()));
        when(
          () => harness.detailService.copyCard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: targetBoardId,
            targetListId: targetBoardListId,
          ),
        ).thenAnswer((_) async => Right(_card(title: 'Позвонить')));

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await _openCardMenuAction(tester, _cardId, 'Копировать');
        await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
        await _frames(tester);
        await tester.tap(find.text('Пустая').last);
        await _frames(tester);

        expect(find.text('На выбранной доске нет колонок'), findsOneWidget);
        expect(_dialogButton(tester).onPressed, isNull);

        await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
        await _frames(tester);
        await tester.tap(find.text('Архив').last);
        await _frames(tester);

        expect(_dialogButton(tester).onPressed, isNotNull);
        await tester.tap(_dialogSubmit());
        await _frames(tester);

        expect(find.text('Копировать карточку'), findsNothing);
        verify(
          () => harness.detailService.copyCard(
            ownerId: _user.id,
            sourceBoardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            targetBoardId: targetBoardId,
            targetListId: targetBoardListId,
          ),
        ).called(1);
      },
    );
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс', () {
    const item1Id = '123e4567-e89b-42d3-a456-426614174111';
    const item2Id = '123e4567-e89b-42d3-a456-426614174112';
    const item3Id = '123e4567-e89b-42d3-a456-426614174113';

    ChecklistItem makeItem(
      String id,
      String title, {
      bool isCompleted = false,
      double position = 1024,
    }) {
      return ChecklistItem(
        id: UniqueId.fromTrustedString(id),
        cardId: const UniqueId.fromTrustedString(_cardId),
        title: ChecklistItemTitle.fromTrustedString(title),
        isCompleted: isCompleted,
        position: Position.fromTrustedDouble(position),
      );
    }

    BoardDetail detailWithCards(List<KanbanCard> cards) {
      return _detail(
        lists: [
          BoardListWithCards(
            list: _column(id: _listId, title: 'Сделать', position: 1024),
            cards: cards,
          ),
        ],
      );
    }

    testWidgets(
      'Scenario: Отображение бейджа прогресса на плитке карточки — скрыт при '
      '0, обычный 2/5 и зелёный 3/3',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await harness.pump(tester);

        await harness.show(
          tester,
          detailWithCards([
            _card(title: 'Пустая'),
            KanbanCard(
              id: const UniqueId.fromTrustedString(_otherCardId),
              listId: const UniqueId.fromTrustedString(_listId),
              title: CardTitle.fromTrustedString('Частичная'),
              description: CardDescription.fromTrustedString(''),
              position: Position.fromTrustedDouble(2048),
              createdAt: DateTime.utc(2026, 12, 5, 12, 2),
              checklistItems: [
                for (var i = 0; i < 5; i++)
                  makeItem(
                    '123e4567-e89b-42d3-a456-42661417420$i',
                    'П$i',
                    isCompleted: i < 2,
                    position: 1024.0 * (i + 1),
                  ),
              ],
            ),
            KanbanCard(
              id: const UniqueId.fromTrustedString(_thirdCardId),
              listId: const UniqueId.fromTrustedString(_listId),
              title: CardTitle.fromTrustedString('Завершённая'),
              description: CardDescription.fromTrustedString(''),
              position: Position.fromTrustedDouble(3072),
              createdAt: DateTime.utc(2026, 12, 5, 12, 3),
              checklistItems: [
                for (var i = 0; i < 3; i++)
                  makeItem(
                    '123e4567-e89b-42d3-a456-42661417430$i',
                    'Г$i',
                    isCompleted: true,
                    position: 1024.0 * (i + 1),
                  ),
              ],
            ),
          ]),
        );

        expect(find.byKey(cardChecklistBadgeKey(_cardId)), findsNothing);
        expect(find.byKey(cardChecklistBadgeKey(_otherCardId)), findsOneWidget);
        expect(find.text('2/5'), findsOneWidget);
        expect(find.byKey(cardChecklistBadgeKey(_thirdCardId)), findsOneWidget);
        expect(find.text('3/3'), findsOneWidget);

        final doneBadge = tester.widget<DecoratedBox>(
          find.byKey(cardChecklistBadgeKey(_thirdCardId)),
        );
        expect(
          (doneBadge.decoration as BoxDecoration).color,
          completedChecklistColor,
        );
      },
    );

    testWidgets(
      'Scenario: Добавление, отметка, снятие, редактирование и удаление '
      'пунктов с зачёркиванием и мгновенным пересчётом в диалоге и на плитке',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));

        final items = <ChecklistItem>[
          makeItem(item1Id, 'Сборка', isCompleted: true),
          makeItem(item2Id, 'Тесты', position: 2048),
        ];

        void emitCurrent() {
          harness.details.add(
            Right(
              detailWithCards([
                _card(title: 'Позвонить', checklistItems: [...items]),
              ]),
            ),
          );
        }

        when(
          () => harness.detailService.addChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: any(named: 'title'),
          ),
        ).thenAnswer((invocation) async {
          final title = invocation.namedArguments[#title] as String;
          if (title.trim().isEmpty) {
            return const Left(KanbanFailure.emptyChecklistItemTitle());
          }
          if (title.trim().length > 200) {
            return const Left(KanbanFailure.checklistItemTitleTooLong());
          }
          final created = makeItem(item3Id, title.trim(), position: 3072);
          items.add(created);
          emitCurrent();
          return Right(created);
        });

        when(
          () => harness.detailService.toggleChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: any(named: 'itemId'),
            isCompleted: any(named: 'isCompleted'),
          ),
        ).thenAnswer((invocation) async {
          final id = invocation.namedArguments[#itemId] as UniqueId;
          final completed = invocation.namedArguments[#isCompleted] as bool;
          final idx = items.indexWhere((e) => e.id == id);
          items[idx] = items[idx].copyWith(isCompleted: completed);
          emitCurrent();
          return const Right(unit);
        });

        when(
          () => harness.detailService.updateChecklistItemTitle(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: any(named: 'itemId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((invocation) async {
          final id = invocation.namedArguments[#itemId] as UniqueId;
          final title = invocation.namedArguments[#title] as String;
          final idx = items.indexWhere((e) => e.id == id);
          items[idx] = items[idx].copyWith(
            title: ChecklistItemTitle.fromTrustedString(title.trim()),
          );
          emitCurrent();
          return const Right(unit);
        });

        when(
          () => harness.detailService.deleteChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: any(named: 'itemId'),
          ),
        ).thenAnswer((invocation) async {
          final id = invocation.namedArguments[#itemId] as UniqueId;
          items.removeWhere((e) => e.id == id);
          emitCurrent();
          return const Right(unit);
        });

        await harness.pump(tester);
        emitCurrent();
        await tester.pump();

        expect(find.text('1/2'), findsOneWidget);

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);

        expect(find.text('Чек-лист'), findsOneWidget);
        expect(find.text('1/2'), findsNWidgets(2));
        expect(
          find.byKey(const Key('dialog-checklist-progress-bar')),
          findsOneWidget,
        );
        expect(
          tester.widget<Text>(find.text('Сборка')).style?.decoration,
          TextDecoration.lineThrough,
        );
        expect(
          tester.widget<Text>(find.text('Тесты')).style?.decoration,
          isNot(TextDecoration.lineThrough),
        );
        _expectNoMaxLength(tester);

        // Validation error on empty input keeps dialog open and items intact.
        await tester.enterText(
          find.byKey(const Key('checklist-add-field')),
          '   ',
        );
        await tester.tap(find.byKey(const Key('checklist-add-button')));
        await _frames(tester);
        expect(
          find.text('Текст пункта чек-листа не может быть пустым'),
          findsOneWidget,
        );

        // Add third item -> progress becomes 1/3 in dialog and on tile.
        await tester.enterText(
          find.byKey(const Key('checklist-add-field')),
          'Документация',
        );
        await tester.tap(find.byKey(const Key('checklist-add-button')));
        await _frames(tester);
        expect(find.text('1/3'), findsNWidgets(2));
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('checklist-add-field')))
              .controller
              ?.text,
          isEmpty,
        );

        // Toggle 'Тесты' -> checked with lineThrough, progress 2/3.
        await tester.tap(find.text('Тесты'));
        await _frames(tester);
        expect(
          tester.widget<Text>(find.text('Тесты')).style?.decoration,
          TextDecoration.lineThrough,
        );
        expect(find.text('2/3'), findsNWidgets(2));

        // Uncheck 'Сборка' -> lineThrough removed, progress 1/3.
        await tester.tap(find.text('Сборка'));
        await _frames(tester);
        expect(
          tester.widget<Text>(find.text('Сборка')).style?.decoration,
          isNot(TextDecoration.lineThrough),
        );
        expect(find.text('1/3'), findsNWidgets(2));

        // Inline edit item3: Escape cancels inline edit WITHOUT closing dialog.
        final item3Row = find.byKey(
          const ValueKey<String>('checklist-item-$item3Id'),
        );
        await tester.tap(
          find.descendant(
            of: item3Row,
            matching: find.byTooltip('Редактировать пункт'),
          ),
        );
        await _frames(tester);
        expect(
          find.byKey(const Key('checklist-item-edit-field')),
          findsOneWidget,
        );
        _expectNoMaxLength(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(
          find.byKey(const Key('checklist-item-edit-field')),
          findsNothing,
        );
        expect(find.text('Редактировать карточку'), findsOneWidget);

        // Inline edit item3 and submit via Enter/check button.
        await tester.tap(
          find.descendant(
            of: item3Row,
            matching: find.byTooltip('Редактировать пункт'),
          ),
        );
        await _frames(tester);
        await tester.enterText(
          find.byKey(const Key('checklist-item-edit-field')),
          'Обновить PDF',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await _frames(tester);
        expect(find.text('Обновить PDF'), findsOneWidget);

        // Delete item2 ('Тесты', which was completed) -> 0/2 in dialog & tile.
        final item2Row = find.byKey(
          const ValueKey<String>('checklist-item-$item2Id'),
        );
        await tester.tap(
          find.descendant(
            of: item2Row,
            matching: find.byTooltip('Удалить пункт'),
          ),
        );
        await _frames(tester);
        expect(find.text('0/2'), findsNWidgets(2));
        expect(find.text('Тесты'), findsNothing);
      },
    );

    testWidgets(
      'во время мутации чек-листа блокируются PopScope/Escape, Отмена, '
      'Сохранить и Удалить',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));
        final gate = Completer<Either<KanbanFailure, ChecklistItem>>();
        when(
          () => harness.detailService.addChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: 'Ждущий пункт',
          ),
        ).thenAnswer((_) => gate.future);

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.enterText(
          find.byKey(const Key('checklist-add-field')),
          'Ждущий пункт',
        );
        await tester.tap(find.byKey(const Key('checklist-add-button')));
        await tester.pump();

        expect(
          tester.widget<TextField>(fieldLabeled('Название')).enabled,
          isTrue,
        );
        expect(
          tester.widget<TextField>(fieldLabeled('Название')).readOnly,
          isTrue,
        );
        expect(
          tester.widget<TextField>(fieldLabeled('Описание')).enabled,
          isTrue,
        );
        expect(
          tester.widget<TextField>(fieldLabeled('Описание')).readOnly,
          isTrue,
        );
        expect(
          tester.widget<FilledButton>(_editDialogSubmit()).onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Отмена'))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Удалить'))
              .onPressed,
          isNull,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.text('Редактировать карточку'), findsOneWidget);

        gate.complete(Right(makeItem(item1Id, 'Ждущий пункт')));
        await _frames(tester);
        expect(find.text('0/1'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(_editDialogSubmit()).onPressed,
          isNotNull,
        );
        expect(
          tester.widget<TextField>(fieldLabeled('Название')).readOnly,
          isFalse,
        );
      },
    );

    testWidgets(
      'Enter в поле добавления оставляет фокус в поле для ввода следующего '
      'пункта подряд',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));
        var seq = 0;
        final items = <ChecklistItem>[];
        when(
          () => harness.detailService.addChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: any(named: 'title'),
          ),
        ).thenAnswer((invocation) async {
          seq++;
          final title = (invocation.namedArguments[#title] as String).trim();
          final created = makeItem(
            seq == 1 ? item1Id : item2Id,
            title,
            position: seq * 1024.0,
          );
          items.add(created);
          harness.details.add(
            Right(
              detailWithCards([
                _card(title: 'Позвонить', checklistItems: [...items]),
              ]),
            ),
          );
          return Right(created);
        });

        await harness.pump(tester);
        await harness.show(tester, _withCard(description: ''));
        await tester.tap(find.text('Позвонить'));
        await _frames(tester);

        final addField = find.byKey(const Key('checklist-add-field'));
        await tester.enterText(addField, 'Первый');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await _frames(tester);
        expect(find.text('Первый'), findsOneWidget);

        // Immediately type a second item without re-tapping the field.
        final editable = tester.widget<EditableText>(
          find.descendant(of: addField, matching: find.byType(EditableText)),
        );
        expect(editable.focusNode.hasFocus, isTrue);

        tester.testTextInput.enterText('Второй');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await _frames(tester);
        expect(find.text('Второй'), findsOneWidget);
        expect(find.text('0/2'), findsNWidgets(2));
      },
    );

    testWidgets(
      'после ошибки inline-редактирования Escape отменяет редактирование '
      'пункта, сохраняя несохранённые правки карточки, а второй Escape '
      'закрывает диалог',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));
        when(
          () => harness.detailService.updateChecklistItemTitle(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: const UniqueId.fromTrustedString(item1Id),
            title: any(named: 'title'),
          ),
        ).thenAnswer(
          (_) async => const Left(KanbanFailure.emptyChecklistItemTitle()),
        );

        await harness.pump(tester);
        await harness.show(
          tester,
          detailWithCards([
            _card(
              title: 'Позвонить',
              checklistItems: [makeItem(item1Id, 'Сборка')],
            ),
          ]),
        );

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.enterText(fieldLabeled('Название'), 'Черновик названия');

        await tester.tap(find.byTooltip('Редактировать пункт'));
        await _frames(tester);
        await tester.enterText(
          find.byKey(const Key('checklist-item-edit-field')),
          '   ',
        );
        await tester.tap(find.byTooltip('Сохранить пункт'));
        await _frames(tester);

        expect(
          find.text('Текст пункта чек-листа не может быть пустым'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('checklist-item-edit-field')),
          findsOneWidget,
        );

        // First Escape cancels inline edit only; card dialog & draft remain.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(
          find.byKey(const Key('checklist-item-edit-field')),
          findsNothing,
        );
        expect(find.text('Редактировать карточку'), findsOneWidget);
        expect(
          tester.widget<TextField>(fieldLabeled('Название')).controller?.text,
          'Черновик названия',
        );

        // Second Escape closes the dialog without saving card edits.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);
        expect(find.text('Редактировать карточку'), findsNothing);
      },
    );

    testWidgets(
      'кнопка «Сохранить» сначала сохраняет активное inline-редактирование '
      'пункта и при ошибке не закрывает диалог и не вызывает updateCard',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));
        when(
          () => harness.detailService.updateChecklistItemTitle(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: const UniqueId.fromTrustedString(item1Id),
            title: any(named: 'title'),
          ),
        ).thenAnswer((invocation) async {
          final raw = invocation.namedArguments[#title] as String;
          if (raw.trim().isEmpty) {
            return const Left(KanbanFailure.emptyChecklistItemTitle());
          }
          return const Right(unit);
        });
        when(
          () => harness.detailService.updateCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) async => const Right(unit));

        await harness.pump(tester);
        await harness.show(
          tester,
          detailWithCards([
            _card(
              title: 'Позвонить',
              checklistItems: [makeItem(item1Id, 'Сборка')],
            ),
          ]),
        );

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        await tester.tap(find.byTooltip('Редактировать пункт'));
        await _frames(tester);
        await tester.enterText(
          find.byKey(const Key('checklist-item-edit-field')),
          '   ',
        );
        await tester.tap(_editDialogSubmit());
        await _frames(tester);

        expect(
          find.text('Текст пункта чек-листа не может быть пустым'),
          findsOneWidget,
        );
        expect(find.text('Редактировать карточку'), findsOneWidget);
        verifyNever(
          () => harness.detailService.updateCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('checklist-item-edit-field')),
          'Новая сборка',
        );
        await tester.tap(_editDialogSubmit());
        await _frames(tester);

        verify(
          () => harness.detailService.updateChecklistItemTitle(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: const UniqueId.fromTrustedString(item1Id),
            title: 'Новая сборка',
          ),
        ).called(1);
        verify(
          () => harness.detailService.updateCard(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            title: 'Позвонить',
            description: '',
          ),
        ).called(1);
        expect(find.text('Редактировать карточку'), findsNothing);
      },
    );

    testWidgets('Scenario: Создание карточки сразу с чек-листом, отметкой, '
        'перестановкой, inline-редактированием и отменой без записи в БД', (
      tester,
    ) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await _surface(tester, const Size(1280, 900));

      when(
        () => harness.detailService.createCard(
          ownerId: _user.id,
          boardId: _board(),
          listId: const UniqueId.fromTrustedString(_listId),
          title: any(named: 'title'),
          description: any(named: 'description'),
          checklistItems: any(named: 'checklistItems'),
        ),
      ).thenAnswer((_) async => Right(_card(title: 'Релиз 1.7')));

      await harness.pump(tester);
      await harness.show(tester, _oneColumn());

      // Open CreateCardDialog, add draft items, then cancel -> createCard
      // NOT called.
      await tester.tap(find.text('Добавить карточку'));
      await _frames(tester);
      await tester.enterText(
        find.byKey(const Key('checklist-add-field')),
        'Черновик 1',
      );
      await tester.tap(find.byKey(const Key('checklist-add-button')));
      await _frames(tester);
      expect(find.text('Черновик 1'), findsOneWidget);
      expect(find.text('0/1'), findsOneWidget);

      await tester.tap(find.text('Отмена'));
      await _frames(tester);
      expect(find.text('Новая карточка'), findsNothing);
      verifyNever(
        () => harness.detailService.createCard(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          listId: any(named: 'listId'),
          title: any(named: 'title'),
          description: any(named: 'description'),
          checklistItems: any(named: 'checklistItems'),
        ),
      );

      // Reopen CreateCardDialog -> clean draft checklist.
      await tester.tap(find.text('Добавить карточку'));
      await _frames(tester);
      expect(find.text('Черновик 1'), findsNothing);

      await tester.enterText(fieldLabeled('Название'), 'Релиз 1.7');
      await tester.enterText(fieldLabeled('Описание'), 'Описание релиза');

      final addField = find.byKey(const Key('checklist-add-field'));
      for (final label in const ['Сборка', 'Тесты', 'Релиз']) {
        await tester.enterText(addField, label);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await _frames(tester);
      }
      expect(find.text('0/3'), findsOneWidget);

      // Check 'Сборка' -> strikethrough + live 1/3.
      await tester.tap(find.text('Сборка'));
      await _frames(tester);
      expect(
        tester.widget<Text>(find.text('Сборка')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('1/3'), findsOneWidget);

      // Drag 'Релиз' (index 2) before 'Тесты' (slot 1) -> order: Сборка,
      // Релиз, Тесты.
      final handles = find.byTooltip('Переместить пункт');
      expect(handles, findsNWidgets(3));
      await tester.ensureVisible(handles.at(2));
      final from = tester.getCenter(handles.at(2));
      final to = tester.getCenter(find.byKey(checklistItemSlotKey(1)));
      final gesture = await _hoverDrag(tester, from: from, to: to);
      await tester.pump();
      expect(find.byKey(checklistInsertionIndicatorKey), findsOneWidget);
      await gesture.up();
      await _frames(tester);

      expect(
        tester.getTopLeft(find.text('Релиз')).dy,
        lessThan(tester.getTopLeft(find.text('Тесты')).dy),
      );

      // Start inline edit on 'Тесты' -> Escape cancels inline edit only.
      await tester.tap(find.byTooltip('Редактировать пункт').last);
      await _frames(tester);
      expect(
        find.byKey(const Key('checklist-item-edit-field')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(find.byKey(const Key('checklist-item-edit-field')), findsNothing);
      expect(find.text('Новая карточка'), findsOneWidget);

      // Start inline edit on 'Тесты', modify without pressing Enter, then
      // put unsubmitted text in addField -> 'Создать' commits inline edit
      // and ignores unsubmitted addField text.
      await tester.tap(find.byTooltip('Редактировать пункт').last);
      await _frames(tester);
      await tester.enterText(
        find.byKey(const Key('checklist-item-edit-field')),
        'Прогнать тесты',
      );
      await tester.enterText(addField, 'Неотправленный текст');
      await tester.tap(_editDialogSubmit());
      await _frames(tester);

      expect(find.text('Новая карточка'), findsNothing);
      final captured =
          verify(
                () => harness.detailService.createCard(
                  ownerId: _user.id,
                  boardId: _board(),
                  listId: const UniqueId.fromTrustedString(_listId),
                  title: 'Релиз 1.7',
                  description: 'Описание релиза',
                  checklistItems: captureAny(named: 'checklistItems'),
                ),
              ).captured.single
              as List<ChecklistItemInput>;
      expect(captured, const [
        (title: 'Сборка', isCompleted: true),
        (title: 'Релиз', isCompleted: false),
        (title: 'Прогнать тесты', isCompleted: false),
      ]);
    });

    testWidgets('Scenario: Перестановка пунктов чек-листа перетаскиванием в '
        'EditCardDialog — успех, no-op, откат при ошибке и блокировка при '
        'inline-редактировании', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await _surface(tester, const Size(1280, 900));

      final items = <ChecklistItem>[
        makeItem(item1Id, 'A', position: 1024),
        makeItem(item2Id, 'B', position: 2048),
        makeItem(item3Id, 'C', position: 3072),
      ];

      var failNext = false;
      when(
        () => harness.detailService.reorderChecklistItems(
          ownerId: _user.id,
          boardId: _board(),
          cardId: const UniqueId.fromTrustedString(_cardId),
          itemId: any(named: 'itemId'),
          targetIndex: any(named: 'targetIndex'),
        ),
      ).thenAnswer((invocation) async {
        if (failNext) {
          return const Left(KanbanFailure.databaseFailure());
        }
        final itemId = invocation.namedArguments[#itemId] as UniqueId;
        final targetIndex = invocation.namedArguments[#targetIndex] as int;
        final idx = items.indexWhere((e) => e.id == itemId);
        final moved = items.removeAt(idx);
        items.insert(targetIndex, moved);
        harness.details.add(
          Right(
            detailWithCards([
              _card(title: 'Позвонить', checklistItems: [...items]),
            ]),
          ),
        );
        return const Right(unit);
      });

      await harness.pump(tester);
      await harness.show(
        tester,
        detailWithCards([
          _card(title: 'Позвонить', checklistItems: [...items]),
        ]),
      );

      await tester.tap(find.text('Позвонить'));
      await _frames(tester);

      // No-op drop of C (index 2) onto slot 2 does not show indicator or
      // call service.
      final noOpGesture = await _hoverDrag(
        tester,
        from: tester.getCenter(find.byKey(checklistItemHandleKey(item3Id))),
        to: tester.getCenter(find.byKey(checklistItemSlotKey(2))),
      );
      expect(find.byKey(checklistInsertionIndicatorKey), findsNothing);
      await noOpGesture.up();
      await _frames(tester);
      _expectChecklistDragIdle(tester, const [item1Id, item2Id, item3Id]);
      verifyNever(
        () => harness.detailService.reorderChecklistItems(
          ownerId: any(named: 'ownerId'),
          boardId: any(named: 'boardId'),
          cardId: any(named: 'cardId'),
          itemId: any(named: 'itemId'),
          targetIndex: any(named: 'targetIndex'),
        ),
      );

      // Drag C (index 2) before A (slot 0) -> targetIndex = 0, order C, A, B.
      final moveGesture = await _hoverDrag(
        tester,
        from: tester.getCenter(find.byKey(checklistItemHandleKey(item3Id))),
        to: tester.getCenter(find.byKey(checklistItemSlotKey(0))),
      );
      expect(find.byKey(checklistInsertionIndicatorKey), findsOneWidget);
      await moveGesture.up();
      await _frames(tester);

      verify(
        () => harness.detailService.reorderChecklistItems(
          ownerId: _user.id,
          boardId: _board(),
          cardId: const UniqueId.fromTrustedString(_cardId),
          itemId: const UniqueId.fromTrustedString(item3Id),
          targetIndex: 0,
        ),
      ).called(1);
      _expectTopToBottom(tester, ['C', 'A', 'B']);

      // Drag disabled during inline edit (maxSimultaneousDrags == 0).
      await tester.tap(find.byTooltip('Редактировать пункт').first);
      await _frames(tester);
      final draggablesDuringEdit = tester
          .widgetList<Draggable<ChecklistItemDragData>>(
            find.byType(Draggable<ChecklistItemDragData>),
          )
          .toList();
      expect(draggablesDuringEdit, isNotEmpty);
      for (final draggable in draggablesDuringEdit) {
        expect(draggable.maxSimultaneousDrags, 0);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _frames(tester);

      // Failure on reorder rolls back UI order and shows error message.
      failNext = true;
      final failGesture = await _hoverDrag(
        tester,
        from: tester.getCenter(find.byKey(checklistItemHandleKey(item1Id))),
        to: tester.getCenter(find.byKey(checklistItemSlotKey(0))),
      );
      await failGesture.up();
      await _frames(tester);

      expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
      _expectTopToBottom(tester, ['C', 'A', 'B']);
    });

    testWidgets(
      'компактное расстояние между пунктами чек-листа в CreateCardDialog и '
      'EditCardDialog без наложений и обрезания',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));

        await harness.pump(tester);
        await harness.show(
          tester,
          detailWithCards([
            _card(
              title: 'Позвонить',
              checklistItems: [
                makeItem(item1Id, 'Первый'),
                makeItem(item2Id, 'Второй', position: 2048),
              ],
            ),
          ]),
        );

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);

        final row1Rect = tester.getRect(
          find.byKey(const ValueKey<String>('checklist-item-$item1Id')),
        );
        final row2Rect = tester.getRect(
          find.byKey(const ValueKey<String>('checklist-item-$item2Id')),
        );
        expect(row1Rect.height, lessThanOrEqualTo(32));
        expect(row2Rect.top - row1Rect.bottom, lessThanOrEqualTo(4));
        expect(row2Rect.top, greaterThanOrEqualTo(row1Rect.bottom));
      },
    );

    testWidgets('Scenario: Ограничение ширины диалога до половины экрана и '
        'автоперенос слов без горизонтального переполнения и вставки '
        r'\n по Enter', (tester) async {
      final harness = _DetailHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      const longWordTitle =
          'ОченьДлинноеНазваниеКарточкиБезПробелов'
          'КотороеДолжноПереноситьсяПоШиринеДиалогаИНеВызыватьПереполнение';
      const longChecklistText =
          'Длинный пункт чек-листа с большим количеством слов и '
          'оченьдлиннымслитнымсловомдляпроверкиавтопереноса';

      await harness.show(
        tester,
        detailWithCards([
          _card(
            title: longWordTitle,
            description: 'Длинное описание ' * 10,
            checklistItems: [makeItem(item1Id, longChecklistText)],
          ),
        ]),
      );

      for (final width in const [800.0, 1280.0]) {
        await _surface(tester, Size(width, 800));

        // Check CreateCardDialog width <= 50% and word wrap + Enter in title.
        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);
        final createDialogSize = tester.getSize(
          find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(createDialogSize.width, lessThanOrEqualTo(width * 0.5 + 0.1));

        await tester.enterText(fieldLabeled('Название'), longWordTitle);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await _frames(tester);
        final titleCtrl = tester
            .widget<TextField>(fieldLabeled('Название'))
            .controller!;
        expect(titleCtrl.text.contains('\n'), isFalse);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);

        // Check EditCardDialog width <= 50% and word wrap in
        // title/description/checklist.
        await tester.tap(find.text(longWordTitle));
        await _frames(tester);
        final editDialogSize = tester.getSize(
          find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(editDialogSize.width, lessThanOrEqualTo(width * 0.5 + 0.1));
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Редактировать пункт'));
        await _frames(tester);
        expect(tester.takeException(), isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _frames(tester);

        await tester.tap(find.text('Отмена'));
        await _frames(tester);
      }
    });

    testWidgets(
      'отмена перетаскивания пункта чек-листа вне списка сбрасывает '
      'прозрачность, удаляет половинные DropTarget и сохраняет кликабельность',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 900));

        final items = <ChecklistItem>[
          makeItem(item1Id, 'Первый пункт', position: 1024),
          makeItem(item2Id, 'Второй пункт', position: 2048),
          makeItem(item3Id, 'Третий пункт', position: 3072),
        ];

        when(
          () => harness.detailService.toggleChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: const UniqueId.fromTrustedString(item1Id),
            isCompleted: true,
          ),
        ).thenAnswer((_) async => const Right(unit));

        await harness.pump(tester);
        await harness.show(
          tester,
          detailWithCards([_card(title: 'Позвонить', checklistItems: items)]),
        );

        await tester.tap(find.text('Позвонить'));
        await _frames(tester);
        _expectChecklistDragIdle(tester, const [item1Id, item2Id, item3Id]);

        final cancelGesture = await _hoverDrag(
          tester,
          from: tester.getCenter(find.byKey(checklistItemHandleKey(item1Id))),
          to: const Offset(10, 10),
        );

        expect(
          tester
              .widget<Opacity>(
                find.descendant(
                  of: find.byKey(
                    const ValueKey<String>('checklist-item-$item1Id'),
                  ),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          0.4,
        );
        expect(
          find.descendant(
            of: find.byType(CardChecklistSection),
            matching: find.byType(DragTarget<ChecklistItemDragData>),
          ),
          findsNWidgets(10),
        );

        await cancelGesture.up();
        await _frames(tester);

        verifyNever(
          () => harness.detailService.reorderChecklistItems(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            itemId: any(named: 'itemId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
        _expectChecklistDragIdle(tester, const [item1Id, item2Id, item3Id]);

        // Row remains clickable once half-targets are cleared.
        await tester.tap(find.text('Первый пункт'));
        await _frames(tester);
        verify(
          () => harness.detailService.toggleChecklistItem(
            ownerId: _user.id,
            boardId: _board(),
            cardId: const UniqueId.fromTrustedString(_cardId),
            itemId: const UniqueId.fromTrustedString(item1Id),
            isCompleted: true,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'автопрокрутка длинного чек-листа при перетаскивании пункта к нижнему '
      'краю области прокрутки диалога',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 600));

        final longIds = <String>[
          for (var i = 0; i < 20; i++)
            '123e4567-e89b-42d3-a456-4266141742${i.toString().padLeft(2, '0')}',
        ];
        final longItems = <ChecklistItem>[
          for (var i = 0; i < longIds.length; i++)
            makeItem(
              longIds[i],
              'Длинный пункт ${i + 1}',
              position: 1024.0 * (i + 1),
            ),
        ];

        await harness.pump(tester);
        await harness.show(
          tester,
          detailWithCards([
            _card(title: 'Большая карточка', checklistItems: longItems),
          ]),
        );

        await tester.tap(find.text('Большая карточка'));
        await _frames(tester);

        final scrollFinder = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(SingleChildScrollView),
        );
        final scrollController = tester
            .widget<SingleChildScrollView>(scrollFinder)
            .controller!;
        expect(scrollController.offset, 0);

        final scrollRect = tester.getRect(scrollFinder);
        final gesture = await _hoverDrag(
          tester,
          from: tester.getCenter(
            find.byKey(checklistItemHandleKey(longIds.first)),
          ),
          to: Offset(scrollRect.center.dx, scrollRect.bottom - 12),
        );
        await tester.pump(const Duration(milliseconds: 240));

        expect(scrollController.offset, greaterThan(0));

        await gesture.moveTo(const Offset(10, 10));
        await tester.pump();
        await gesture.up();
        await _frames(tester);
        _expectChecklistDragIdle(tester, longIds);
      },
    );

    testWidgets(
      'ошибка создания карточки видна над кнопками действий при длинном '
      'чек-листе без прокрутки вниз',
      (tester) async {
        final harness = _DetailHarness();
        addTearDown(harness.dispose);
        await _surface(tester, const Size(1280, 600));

        when(
          () => harness.detailService.createCard(
            ownerId: _user.id,
            boardId: _board(),
            listId: const UniqueId.fromTrustedString(_listId),
            title: '',
            description: '',
            checklistItems: any(named: 'checklistItems'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));

        await harness.pump(tester);
        await harness.show(tester, detailWithCards(const []));

        await tester.tap(find.text('Добавить карточку'));
        await _frames(tester);

        final addField = find.byKey(const Key('checklist-add-field'));
        final addButton = find.byKey(const Key('checklist-add-button'));
        for (var i = 1; i <= 15; i++) {
          await tester.enterText(addField, 'Пункт $i');
          await tester.ensureVisible(addButton);
          await tester.tap(addButton);
          await _frames(tester);
        }

        final scrollFinder = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(SingleChildScrollView),
        );
        final scrollController = tester
            .widget<SingleChildScrollView>(scrollFinder)
            .controller!;
        expect(scrollController.position.maxScrollExtent, greaterThan(0));
        scrollController.jumpTo(0);
        await tester.pump();

        await tester.tap(_editDialogSubmit());
        await _frames(tester);

        final errorFinder = find.byKey(const Key('card-dialog-error-text'));
        expect(errorFinder, findsOneWidget);
        expect(
          tester.widget<Text>(errorFinder).data,
          'Название не может быть пустым',
        );

        final dialogRect = tester.getRect(find.byType(Dialog).first);
        final scrollRect = tester.getRect(scrollFinder);
        final errorRect = tester.getRect(errorFinder);
        expect(errorRect.top, greaterThanOrEqualTo(scrollRect.bottom));
        expect(errorRect.bottom, lessThanOrEqualTo(dialogRect.bottom));
      },
    );

    test(
      'handleSingleLineEnterKeyEvent игнорирует Enter во время активного IME '
      'composing и срабатывает после завершения ввода',
      () {
        final controller = TextEditingController.fromValue(
          const TextEditingValue(
            text: '日本',
            composing: TextRange(start: 0, end: 2),
          ),
        );
        addTearDown(controller.dispose);

        var enterCount = 0;
        const enterEvent = KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.enter,
          logicalKey: LogicalKeyboardKey.enter,
          timeStamp: Duration.zero,
        );

        final duringComposing = handleSingleLineEnterKeyEvent(
          enterEvent,
          controller: controller,
          onEnter: () => enterCount++,
        );
        expect(duringComposing, KeyEventResult.ignored);
        expect(enterCount, 0);

        controller.value = const TextEditingValue(text: '日本');
        final afterComposing = handleSingleLineEnterKeyEvent(
          enterEvent,
          controller: controller,
          onEnter: () => enterCount++,
        );
        expect(afterComposing, KeyEventResult.handled);
        expect(enterCount, 1);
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

Future<void> _openAppBarBoardMenuAction(
  WidgetTester tester,
  String itemLabel,
) async {
  await tester.tap(find.byKey(const Key('board_menu_button')));
  await _frames(tester);
  await tester.tap(find.text(itemLabel));
  await _frames(tester);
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

Finder _cardMenuButton(String cardId) {
  return find.descendant(
    of: find.byKey(ValueKey<String>(cardId)),
    matching: find.byTooltip('Действия с карточкой'),
  );
}

Future<void> _openCardMenuAction(
  WidgetTester tester,
  String cardId,
  String itemLabel,
) async {
  await tester.tap(_cardMenuButton(cardId));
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

FilledButton _editDialogButton(WidgetTester tester) {
  return tester.widget<FilledButton>(_editDialogSubmit());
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
  String colorHex = '#0079BF',
  List<BoardListWithCards> lists = const [],
}) {
  return BoardDetail(
    board: Board(
      id: _board(),
      ownerId: _user.id,
      title: BoardTitle.fromTrustedString(title),
      color: BoardColor.fromTrustedString(colorHex),
      position: Position.fromTrustedDouble(1024),
      createdAt: DateTime.utc(2026, 12, 5, 12),
    ),
    lists: lists,
  );
}

BoardList _column({
  required String id,
  required String title,
  required double position,
  String? colorHex,
}) {
  return BoardList(
    id: UniqueId.fromTrustedString(id),
    boardId: _board(),
    title: ListTitle.fromTrustedString(title),
    position: Position.fromTrustedDouble(position),
    color: colorHex == null ? null : BoardColor.fromTrustedString(colorHex),
  );
}

KanbanCard _card({
  required String title,
  String description = '',
  String? colorHex,
  List<ChecklistItem> checklistItems = const <ChecklistItem>[],
}) {
  return KanbanCard(
    id: const UniqueId.fromTrustedString(_cardId),
    listId: const UniqueId.fromTrustedString(_listId),
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(description),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12, 1),
    color: colorHex == null ? null : BoardColor.fromTrustedString(colorHex),
    checklistItems: checklistItems,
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

BoardDetail _withCard({required String description, String? colorHex}) {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          _card(
            title: 'Позвонить',
            description: description,
            colorHex: colorHex,
          ),
        ],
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

BoardDetail _threeLists() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: const [],
      ),
      BoardListWithCards(
        list: _column(id: _otherListId, title: 'В работе', position: 2048),
        cards: const [],
      ),
      BoardListWithCards(
        list: _column(id: _thirdListId, title: 'Готово', position: 3072),
        cards: const [],
      ),
    ],
  );
}

BoardDetail _wideLists() {
  return _detail(
    lists: [
      for (var index = 0; index < 4; index++)
        BoardListWithCards(
          list: _column(
            id: index == 0 ? _listId : _wideListId(index),
            title: 'Колонка $index',
            position: 1024.0 * (index + 1),
          ),
          cards: const [],
        ),
    ],
  );
}

String _wideListId(int index) {
  return '123e4567-e89b-42d3-a456-42661417410$index';
}

BoardDetail _abcColumn() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          _task(
            id: _cardId,
            listId: _listId,
            title: 'Позвонить',
            position: 1024,
          ),
          _task(
            id: _otherCardId,
            listId: _listId,
            title: 'Написать',
            position: 2048,
          ),
          _task(
            id: _thirdCardId,
            listId: _listId,
            title: 'Проверить',
            position: 3072,
          ),
        ],
      ),
    ],
  );
}

BoardDetail _twoColumnCards() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          _task(
            id: _cardId,
            listId: _listId,
            title: 'Позвонить',
            position: 1024,
          ),
        ],
      ),
      BoardListWithCards(
        list: _column(id: _otherListId, title: 'В работе', position: 2048),
        cards: [
          _task(
            id: _cardXId,
            listId: _otherListId,
            title: 'Черновик',
            position: 1024,
          ),
          _task(
            id: _cardYId,
            listId: _otherListId,
            title: 'Ревью',
            position: 2048,
          ),
        ],
      ),
    ],
  );
}

BoardDetail _cardAndEmptyColumn() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          _task(
            id: _cardId,
            listId: _listId,
            title: 'Позвонить',
            position: 1024,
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

BoardDetail _tallColumn() {
  return _detail(
    lists: [
      BoardListWithCards(
        list: _column(id: _listId, title: 'Сделать', position: 1024),
        cards: [
          for (var index = 0; index < 12; index++)
            _task(
              id: index == 0 ? _cardId : _tallCardId(index),
              listId: _listId,
              title: 'Карточка $index',
              position: 1024.0 * (index + 1),
            ),
        ],
      ),
    ],
  );
}

String _tallCardId(int index) {
  final suffix = index.toString().padLeft(2, '0');
  return '123e4567-e89b-42d3-a456-4266141741$suffix';
}

KanbanCard _task({
  required String id,
  required String listId,
  required String title,
  required double position,
}) {
  return KanbanCard(
    id: UniqueId.fromTrustedString(id),
    listId: UniqueId.fromTrustedString(listId),
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(''),
    position: Position.fromTrustedDouble(position),
    createdAt: DateTime.utc(2026, 12, 5, 12, 1),
  );
}

Future<void> _surface(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Future<TestGesture> _hoverDrag(
  WidgetTester tester, {
  required Offset from,
  required Offset to,
}) async {
  final gesture = await tester.startGesture(
    from,
    kind: PointerDeviceKind.mouse,
  );
  await tester.pump();
  await gesture.moveTo(to);
  await tester.pump();
  return gesture;
}

Future<void> _dropCard(
  WidgetTester tester, {
  required Key fromKey,
  required Key toKey,
}) async {
  final from = tester.getCenter(find.byKey(fromKey));
  final to = tester.getCenter(find.byKey(toKey));
  final gesture = await _hoverDrag(tester, from: from, to: to);
  await gesture.up();
}

void _expectLeftToRight(WidgetTester tester, List<String> titles) {
  for (var index = 1; index < titles.length; index++) {
    expect(
      tester.getTopLeft(find.text(titles[index - 1])).dx,
      lessThan(tester.getTopLeft(find.text(titles[index])).dx),
    );
  }
}

void _expectChecklistDragIdle(WidgetTester tester, List<String> itemIds) {
  expect(
    find.descendant(
      of: find.byType(CardChecklistSection),
      matching: find.byKey(checklistInsertionIndicatorKey),
    ),
    findsNothing,
  );
  expect(
    find.descendant(
      of: find.byType(CardChecklistSection),
      matching: find.byType(DragTarget<ChecklistItemDragData>),
    ),
    findsNWidgets(itemIds.length + 1),
  );
  for (final id in itemIds) {
    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byKey(ValueKey<String>('checklist-item-$id')),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 1.0);
  }
}

void _expectTopToBottom(WidgetTester tester, List<String> titles) {
  for (var index = 1; index < titles.length; index++) {
    expect(
      tester.getTopLeft(find.text(titles[index - 1])).dy,
      lessThan(tester.getTopLeft(find.text(titles[index])).dy),
    );
  }
}

void _stubReorder(_DetailHarness harness, Either<KanbanFailure, Unit> result) {
  when(
    () => harness.detailService.reorderLists(
      ownerId: any(named: 'ownerId'),
      boardId: any(named: 'boardId'),
      listId: any(named: 'listId'),
      targetIndex: any(named: 'targetIndex'),
    ),
  ).thenAnswer((_) async => result);
}

void _stubMove(_DetailHarness harness, Either<KanbanFailure, Unit> result) {
  when(
    () => harness.detailService.moveCard(
      ownerId: any(named: 'ownerId'),
      boardId: any(named: 'boardId'),
      cardId: any(named: 'cardId'),
      targetListId: any(named: 'targetListId'),
      targetIndex: any(named: 'targetIndex'),
    ),
  ).thenAnswer((_) async => result);
}

void _verifyReorderNever(_DetailHarness harness) {
  verifyNever(
    () => harness.detailService.reorderLists(
      ownerId: any(named: 'ownerId'),
      boardId: any(named: 'boardId'),
      listId: any(named: 'listId'),
      targetIndex: any(named: 'targetIndex'),
    ),
  );
}

void _verifyMoveNever(_DetailHarness harness) {
  verifyNever(
    () => harness.detailService.moveCard(
      ownerId: any(named: 'ownerId'),
      boardId: any(named: 'boardId'),
      cardId: any(named: 'cardId'),
      targetListId: any(named: 'targetListId'),
      targetIndex: any(named: 'targetIndex'),
    ),
  );
}

final class _DetailHarness {
  new({AuthState? auth}) {
    authService = _MockAuthService();
    when(() => authService.sessionChanges)
        .thenAnswer((_) => const Stream<SessionChange>.empty());
    boardsService = _MockBoardsService();
    detailService = _MockBoardDetailService();
    preferencesService = _MockUserPreferencesService();
    details = StreamController<Either<KanbanFailure, BoardDetail>>.broadcast();
    when(() => boardsService.watchBoards(any())).thenAnswer(
      (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
    );
    when(() => preferencesService.watchPreferences(any()))
        .thenAnswer((_) => Stream.value(const Right(UserPreferences.defaults)));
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
  late final _MockUserPreferencesService preferencesService;
  late final StreamController<Either<KanbanFailure, BoardDetail>> details;
  late final AuthBloc authBloc;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: authService),
          RepositoryProvider<BoardsService>.value(value: boardsService),
          RepositoryProvider<BoardDetailService>.value(value: detailService),
          RepositoryProvider<UserPreferencesService>.value(
            value: preferencesService,
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(theme: theme, routerConfig: router),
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

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;
