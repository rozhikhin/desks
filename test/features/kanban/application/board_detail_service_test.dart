import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);
const _boardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174000',
);
const _listId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174001',
);
const _cardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174002',
);
const _targetListId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174003',
);

void main() {
  late _MockKanbanRepository repository;
  late BoardDetailService service;

  setUpAll(() {
    registerFallbackValue(ListTitle.fromTrustedString('fallback'));
    registerFallbackValue(CardTitle.fromTrustedString('fallback'));
    registerFallbackValue(CardDescription.fromTrustedString(''));
    registerFallbackValue(BoardColor.fromTrustedString('#0079BF'));
  });

  setUp(() {
    repository = _MockKanbanRepository();
    service = BoardDetailService(repository);
  });

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    test('watchBoard делегирует поток репозитория', () async {
      final detail = BoardDetail(board: _board(), lists: const []);
      final stream = Stream<Either<KanbanFailure, BoardDetail>>.value(
        Right(detail),
      );
      when(() => repository.watchBoard(ownerId: _ownerId, boardId: _boardId))
          .thenAnswer((_) => stream);

      expect(
        service.watchBoard(ownerId: _ownerId, boardId: _boardId),
        same(stream),
      );
      expect(await stream.first, Right<KanbanFailure, BoardDetail>(detail));
      verify(() => repository.watchBoard(ownerId: _ownerId, boardId: _boardId))
          .called(1);
      verifyNoMoreInteractions(repository);
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    test('Scenario: Первая колонка — валидное название делегируется', () async {
      final list = _list(title: 'Сделать');
      when(
        () => repository.createList(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => Right(list));

      final result = await service.createList(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '  Сделать  ',
      );

      expect(result, Right<KanbanFailure, BoardList>(list));
      final captured = verify(
        () => repository.createList(
          ownerId: _ownerId,
          boardId: _boardId,
          title: captureAny(named: 'title'),
        ),
      ).captured;
      expect((captured.single as ListTitle).getOrCrash(), 'Сделать');
    });

    test('пустое название — emptyTitle, репозиторий не вызывается', () async {
      final result = await service.createList(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '   ',
      );

      expect(
        result,
        const Left<KanbanFailure, BoardList>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test(
      'название длиннее 100 — titleTooLong, репозиторий не вызывается',
      () async {
        final result = await service.createList(
          ownerId: _ownerId,
          boardId: _boardId,
          title: 'а' * 101,
        );

        expect(
          result,
          const Left<KanbanFailure, BoardList>(KanbanFailure.titleTooLong()),
        );
        verifyZeroInteractions(repository);
      },
    );

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.createList(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.createList(
        ownerId: _ownerId,
        boardId: _boardId,
        title: 'Сделать',
      );

      expect(
        result,
        const Left<KanbanFailure, BoardList>(KanbanFailure.boardNotFound()),
      );
    });
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Название и описание', () {
    test('Scenario: Пустое название — репозиторий не вызывается', () async {
      final result = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '   ',
        description: 'а' * 2001,
      );

      expect(
        result,
        const Left<KanbanFailure, KanbanCard>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test(
      'название длиннее 100 — titleTooLong, репозиторий не вызывается',
      () async {
        final result = await service.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: 'а' * 101,
          description: '',
        );

        expect(
          result,
          const Left<KanbanFailure, KanbanCard>(KanbanFailure.titleTooLong()),
        );
        verifyZeroInteractions(repository);
      },
    );

    test('Scenario: Длинное описание — репозиторий не вызывается', () async {
      final result = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Позвонить',
        description: '  ${'а' * 2001}  ',
      );

      expect(
        result,
        const Left<KanbanFailure, KanbanCard>(
          KanbanFailure.descriptionTooLong(),
        ),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Пустое описание — description остаётся пустым', () async {
      final card = _card(title: 'Позвонить');
      when(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => Right(card));

      final result = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Позвонить',
        description: '   ',
      );

      expect(result, Right<KanbanFailure, KanbanCard>(card));
      final captured = verify(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), 'Позвонить');
      expect((captured[1] as CardDescription).getOrCrash(), '');
    });

    test('непустое описание сохраняет внутренний перевод строки', () async {
      final card = _card(title: 'Позвонить', description: 'первая\nвторая');
      when(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => Right(card));

      await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '  Позвонить  ',
        description: '  первая\nвторая  ',
      );

      final captured = verify(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), 'Позвонить');
      expect((captured[1] as CardDescription).getOrCrash(), 'первая\nвторая');
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Позвонить',
        description: '',
      );

      expect(
        result,
        const Left<KanbanFailure, KanbanCard>(KanbanFailure.boardNotFound()),
      );
    });

    test('listNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

      final result = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Позвонить',
        description: 'До пятницы',
      );

      expect(
        result,
        const Left<KanbanFailure, KanbanCard>(KanbanFailure.listNotFound()),
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Переименование', () {
    test('Scenario: Успешное переименование — trim делегируется', () async {
      when(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '  В работе  ',
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      final captured = verify(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: captureAny(named: 'title'),
        ),
      ).captured;
      expect((captured.single as ListTitle).getOrCrash(), 'В работе');
      verifyNoMoreInteractions(repository);
    });

    test('название из 100 символов доходит до репозитория', () async {
      final title = 'а' * 100;
      when(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '  $title  ',
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: captureAny(named: 'title'),
        ),
      ).captured;
      expect((captured.single as ListTitle).getOrCrash(), title);
    });

    test('пустое название — emptyTitle, репозиторий не вызывается', () async {
      final spaces = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '   ',
      );
      final empty = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '',
      );

      expect(
        spaces,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      expect(
        empty,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test(
      'название длиннее 100 — titleTooLong, репозиторий не вызывается',
      () async {
        final result = await service.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: '  ${'а' * 101}  ',
        );

        expect(
          result,
          const Left<KanbanFailure, Unit>(KanbanFailure.titleTooLong()),
        );
        verifyZeroInteractions(repository);
      },
    );

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'В работе',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('listNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

      final result = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'В работе',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.listNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.renameList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.renameList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'В работе',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Удаление', () {
    test('Scenario: Подтверждение удаляет карточки — '
        'deleteList делегирует репозиторию', () async {
      when(
        () => repository.deleteList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.deleteList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      verify(
        () => repository.deleteList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.deleteList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.deleteList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('listNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.deleteList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

      final result = await service.deleteList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.listNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.deleteList(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.deleteList(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Название и описание', () {
    test('Scenario: Пустое название — updateCard, '
        'приоритет над длинным описанием, репозиторий не вызывается', () async {
      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: '   ',
        description: 'а' * 2001,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test('пустое название строкой — emptyTitle, '
        'репозиторий не вызывается', () async {
      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: '',
        description: 'До пятницы',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test('название длиннее 100 — titleTooLong имеет приоритет над длинным '
        'описанием, репозиторий не вызывается', () async {
      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'а' * 101,
        description: 'б' * 2001,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.titleTooLong()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Длинное описание — updateCard, '
        'репозиторий не вызывается', () async {
      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'Позвонить',
        description: '  ${'а' * 2001}  ',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.descriptionTooLong()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Пустое описание — description остаётся пустым', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'Позвонить',
        description: '   ',
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      final captured = verify(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), 'Позвонить');
      expect((captured[1] as CardDescription).getOrCrash(), '');
    });

    test('непустое описание сохраняет внутренний перевод строки', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: '  Позвонить клиенту  ',
        description: '  первая\nвторая  ',
      );

      final captured = verify(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), 'Позвонить клиенту');
      expect((captured[1] as CardDescription).getOrCrash(), 'первая\nвторая');
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Редактирование', () {
    test('Scenario: Успешное сохранение — trim названия и описания', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: '  Позвонить клиенту  ',
        description: '  До пятницы  ',
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      final captured = verify(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), 'Позвонить клиенту');
      expect((captured[1] as CardDescription).getOrCrash(), 'До пятницы');
      verifyNoMoreInteractions(repository);
    });

    test('название из 100 символов и описание из 2000 доходят '
        'до репозитория', () async {
      final title = 'а' * 100;
      final description = 'б' * 2000;
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: title,
        description: description,
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: captureAny(named: 'title'),
          description: captureAny(named: 'description'),
        ),
      ).captured;
      expect((captured[0] as CardTitle).getOrCrash(), title);
      expect((captured[1] as CardDescription).getOrCrash(), description);
    });

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'Позвонить клиенту',
        description: 'До пятницы',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('cardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.cardNotFound()));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'Позвонить клиенту',
        description: 'До пятницы',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.cardNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.updateCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: any(named: 'title'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.updateCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: 'Позвонить клиенту',
        description: 'До пятницы',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Удаление', () {
    test(
      'Scenario: Подтверждение — deleteCard делегирует репозиторию',
      () async {
        when(
          () => repository.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).thenAnswer((_) async => const Right(unit));

        final result = await service.deleteCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
        );

        expect(result, const Right<KanbanFailure, Unit>(unit));
        verify(
          () => repository.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).called(1);
        verifyNoMoreInteractions(repository);
      },
    );

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.deleteCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.deleteCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('cardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.deleteCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.cardNotFound()));

      final result = await service.deleteCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.cardNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.deleteCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.deleteCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Перестановка', () {
    test(
      'Scenario: Перенос в начало — reorderLists делегирует все параметры',
      () async {
        when(
          () => repository.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            targetIndex: 2,
          ),
        ).thenAnswer((_) async => const Right(unit));

        final result = await service.reorderLists(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          targetIndex: 2,
        );

        expect(result, const Right<KanbanFailure, Unit>(unit));
        verify(
          () => repository.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            targetIndex: 2,
          ),
        ).called(1);
        verifyNoMoreInteractions(repository);
      },
    );

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.reorderLists(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          targetIndex: 2,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.reorderLists(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        targetIndex: 2,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('listNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.reorderLists(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          targetIndex: 2,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

      final result = await service.reorderLists(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        targetIndex: 2,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.listNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.reorderLists(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          targetIndex: 2,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.reorderLists(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        targetIndex: 2,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Перетаскивание', () {
    test('Scenario: Ниже внутри той же колонки — '
        'moveCard делегирует все параметры', () async {
      when(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.moveCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        targetListId: _targetListId,
        targetIndex: 1,
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      verify(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.moveCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        targetListId: _targetListId,
        targetIndex: 1,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
    });

    test('listNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));

      final result = await service.moveCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        targetListId: _targetListId,
        targetIndex: 1,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.listNotFound()),
      );
    });

    test('cardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.cardNotFound()));

      final result = await service.moveCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        targetListId: _targetListId,
        targetIndex: 1,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.cardNotFound()),
      );
    });

    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.moveCard(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          targetListId: _targetListId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.moveCard(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        targetListId: _targetListId,
        targetIndex: 1,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
    });
  });

  group(
    'openspec/specs/kanban/lists.md — Requirement: Меню и цвет колонки',
    () {
      test(
        'Scenario: Назначение цвета колонке — валидный цвет делегируется',
        () async {
          when(
            () => repository.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              color: any(named: 'color'),
            ),
          ).thenAnswer((_) async => const Right(unit));

          final result = await service.updateListColor(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            colorHex: '#D29034',
          );

          expect(result, const Right<KanbanFailure, Unit>(unit));
          final captured = verify(
            () => repository.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              color: captureAny(named: 'color'),
            ),
          ).captured;
          expect((captured.single as BoardColor).getOrCrash(), '#D29034');
        },
      );

      test(
        'Scenario: Сброс цвета колонки — null передаётся в репозиторий',
        () async {
          when(
            () => repository.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              color: null,
            ),
          ).thenAnswer((_) async => const Right(unit));

          final result = await service.updateListColor(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            colorHex: null,
          );

          expect(result, const Right<KanbanFailure, Unit>(unit));
          verify(
            () => repository.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              color: null,
            ),
          ).called(1);
        },
      );

      for (final badColor in const <String>['#FFFFFF', '#d29034', '']) {
        test(
          'Scenario: Цвет колонки вне палитры ($badColor) — invalidColor без '
          'вызова репозитория',
          () async {
            final result = await service.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              colorHex: badColor,
            );

            expect(
              result,
              const Left<KanbanFailure, Unit>(KanbanFailure.invalidColor()),
            );
            verifyZeroInteractions(repository);
          },
        );
      }

      for (final failure in const <KanbanFailure>[
        KanbanFailure.boardNotFound(),
        KanbanFailure.listNotFound(),
        KanbanFailure.databaseFailure(),
      ]) {
        test('updateListColor пробрасывает $failure', () async {
          when(
            () => repository.updateListColor(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listId,
              color: any(named: 'color'),
            ),
          ).thenAnswer((_) async => Left(failure));

          final result = await service.updateListColor(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            colorHex: '#D29034',
          );

          expect(result, Left<KanbanFailure, Unit>(failure));
        });
      }
    },
  );

  group(
    'openspec/specs/kanban/cards.md — Requirement: Меню и цвет карточки',
    () {
      test(
        'Scenario: Назначение цвета карточке — валидный цвет делегируется',
        () async {
          when(
            () => repository.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              color: any(named: 'color'),
            ),
          ).thenAnswer((_) async => const Right(unit));

          final result = await service.updateCardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            colorHex: '#B04632',
          );

          expect(result, const Right<KanbanFailure, Unit>(unit));
          final captured = verify(
            () => repository.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              color: captureAny(named: 'color'),
            ),
          ).captured;
          expect((captured.single as BoardColor).getOrCrash(), '#B04632');
        },
      );

      test(
        'Scenario: Сброс цвета карточки — null передаётся в репозиторий',
        () async {
          when(
            () => repository.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              color: null,
            ),
          ).thenAnswer((_) async => const Right(unit));

          final result = await service.updateCardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            colorHex: null,
          );

          expect(result, const Right<KanbanFailure, Unit>(unit));
          verify(
            () => repository.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              color: null,
            ),
          ).called(1);
        },
      );

      for (final badColor in const <String>['#FFFFFF', '#b04632', '']) {
        test(
          'Scenario: Цвет карточки вне палитры ($badColor) — invalidColor без '
          'вызова репозитория',
          () async {
            final result = await service.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              colorHex: badColor,
            );

            expect(
              result,
              const Left<KanbanFailure, Unit>(KanbanFailure.invalidColor()),
            );
            verifyZeroInteractions(repository);
          },
        );
      }

      for (final failure in const <KanbanFailure>[
        KanbanFailure.boardNotFound(),
        KanbanFailure.cardNotFound(),
        KanbanFailure.databaseFailure(),
      ]) {
        test('updateCardColor пробрасывает $failure', () async {
          when(
            () => repository.updateCardColor(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardId,
              color: any(named: 'color'),
            ),
          ).thenAnswer((_) async => Left(failure));

          final result = await service.updateCardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            colorHex: '#B04632',
          );

          expect(result, Left<KanbanFailure, Unit>(failure));
        });
      }
    },
  );

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Перенос карточки между досками', () {
    const targetBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174099',
    );

    test('listBoardsWithLists делегирует запрос репозиторию', () async {
      final boardsWithLists = [
        BoardWithLists(
          board: _board(),
          lists: [_list(title: 'Сделать')],
        ),
      ];
      when(() => repository.listBoardsWithLists(_ownerId))
          .thenAnswer((_) async => Right(boardsWithLists));

      final result = await service.listBoardsWithLists(_ownerId);

      expect(
        result,
        Right<KanbanFailure, List<BoardWithLists>>(boardsWithLists),
      );
      verify(() => repository.listBoardsWithLists(_ownerId)).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('moveCardToBoard делегирует перенос и пробрасывает ошибки', () async {
      when(
        () => repository.moveCardToBoard(
          ownerId: _ownerId,
          sourceBoardId: _boardId,
          cardId: _cardId,
          targetBoardId: targetBoardId,
          targetListId: _targetListId,
        ),
      ).thenAnswer((_) async => const Right(unit));

      final ok = await service.moveCardToBoard(
        ownerId: _ownerId,
        sourceBoardId: _boardId,
        cardId: _cardId,
        targetBoardId: targetBoardId,
        targetListId: _targetListId,
      );
      expect(ok, const Right<KanbanFailure, Unit>(unit));

      for (final failure in const <KanbanFailure>[
        KanbanFailure.boardNotFound(),
        KanbanFailure.listNotFound(),
        KanbanFailure.cardNotFound(),
        KanbanFailure.databaseFailure(),
      ]) {
        when(
          () => repository.moveCardToBoard(
            ownerId: _ownerId,
            sourceBoardId: _boardId,
            cardId: _cardId,
            targetBoardId: targetBoardId,
            targetListId: _targetListId,
          ),
        ).thenAnswer((_) async => Left(failure));

        final err = await service.moveCardToBoard(
          ownerId: _ownerId,
          sourceBoardId: _boardId,
          cardId: _cardId,
          targetBoardId: targetBoardId,
          targetListId: _targetListId,
        );
        expect(err, Left<KanbanFailure, Unit>(failure));
      }
    });
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Копирование карточки', () {
    const targetBoardId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174099',
    );

    test('copyCard делегирует копирование и пробрасывает ошибки', () async {
      final copied = _card(title: 'Копия');
      when(
        () => repository.copyCard(
          ownerId: _ownerId,
          sourceBoardId: _boardId,
          cardId: _cardId,
          targetBoardId: targetBoardId,
          targetListId: _targetListId,
        ),
      ).thenAnswer((_) async => Right(copied));

      final ok = await service.copyCard(
        ownerId: _ownerId,
        sourceBoardId: _boardId,
        cardId: _cardId,
        targetBoardId: targetBoardId,
        targetListId: _targetListId,
      );
      expect(ok, Right<KanbanFailure, KanbanCard>(copied));

      for (final failure in const <KanbanFailure>[
        KanbanFailure.boardNotFound(),
        KanbanFailure.listNotFound(),
        KanbanFailure.cardNotFound(),
        KanbanFailure.databaseFailure(),
      ]) {
        when(
          () => repository.copyCard(
            ownerId: _ownerId,
            sourceBoardId: _boardId,
            cardId: _cardId,
            targetBoardId: targetBoardId,
            targetListId: _targetListId,
          ),
        ).thenAnswer((_) async => Left(failure));

        final err = await service.copyCard(
          ownerId: _ownerId,
          sourceBoardId: _boardId,
          cardId: _cardId,
          targetBoardId: targetBoardId,
          targetListId: _targetListId,
        );
        expect(err, Left<KanbanFailure, KanbanCard>(failure));
      }
    });
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс', () {
    const itemId = UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174099',
    );
    final item = ChecklistItem(
      id: itemId,
      cardId: _cardId,
      title: ChecklistItemTitle.fromTrustedString('Сборка'),
      isCompleted: false,
      position: Position.fromTrustedDouble(1024),
    );

    test('addChecklistItem — валидация пустого и слишком длинного текста '
        'до обращения к репозиторию и форвардинг валидного', () async {
      for (final raw in const ['', '   \n\t']) {
        final emptyRes = await service.addChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: raw,
        );
        expect(
          emptyRes,
          const Left<KanbanFailure, ChecklistItem>(
            KanbanFailure.emptyChecklistItemTitle(),
          ),
        );
      }

      final longRes = await service.addChecklistItem(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: ' ${'а' * 201} ',
      );
      expect(
        longRes,
        const Left<KanbanFailure, ChecklistItem>(
          KanbanFailure.checklistItemTitleTooLong(),
        ),
      );
      verifyZeroInteractions(repository);

      when(
        () => repository.addChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          title: ChecklistItemTitle('Сборка'),
        ),
      ).thenAnswer((_) async => Right(item));

      final ok = await service.addChecklistItem(
        ownerId: _ownerId,
        boardId: _boardId,
        cardId: _cardId,
        title: '  Сборка  ',
      );
      expect(ok, Right<KanbanFailure, ChecklistItem>(item));
    });

    test('toggleChecklistItem и deleteChecklistItem форвардят вызов', () async {
      when(
        () => repository.toggleChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          isCompleted: true,
        ),
      ).thenAnswer((_) async => const Right(unit));
      when(
        () => repository.deleteChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
        ),
      ).thenAnswer((_) async => const Right(unit));

      expect(
        await service.toggleChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          isCompleted: true,
        ),
        const Right<KanbanFailure, Unit>(unit),
      );
      expect(
        await service.deleteChecklistItem(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
        ),
        const Right<KanbanFailure, Unit>(unit),
      );
    });

    test('updateChecklistItemTitle валидирует текст до репозитория', () async {
      expect(
        await service.updateChecklistItemTitle(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          title: '   ',
        ),
        const Left<KanbanFailure, Unit>(
          KanbanFailure.emptyChecklistItemTitle(),
        ),
      );
      expect(
        await service.updateChecklistItemTitle(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          title: 'б' * 201,
        ),
        const Left<KanbanFailure, Unit>(
          KanbanFailure.checklistItemTitleTooLong(),
        ),
      );
      verifyZeroInteractions(repository);

      when(
        () => repository.updateChecklistItemTitle(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          title: ChecklistItemTitle('Обновить PDF'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      expect(
        await service.updateChecklistItemTitle(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          title: ' Обновить PDF ',
        ),
        const Right<KanbanFailure, Unit>(unit),
      );
    });

    test('createCard с чек-листом: порядок валидации (title > description > '
        'checklistItems) и передача черновиков', () async {
      final invalidChecklistRes = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: '   ',
        description: 'а' * 2001,
        checklistItems: const [(title: '   ', isCompleted: false)],
      );
      expect(
        invalidChecklistRes,
        const Left<KanbanFailure, KanbanCard>(KanbanFailure.emptyTitle()),
      );

      final descPriorityRes = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Задача',
        description: 'а' * 2001,
        checklistItems: const [(title: '   ', isCompleted: false)],
      );
      expect(
        descPriorityRes,
        const Left<KanbanFailure, KanbanCard>(
          KanbanFailure.descriptionTooLong(),
        ),
      );

      final emptyItemRes = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Задача',
        description: '',
        checklistItems: const [
          (title: 'Валидный', isCompleted: true),
          (title: '   ', isCompleted: false),
        ],
      );
      expect(
        emptyItemRes,
        const Left<KanbanFailure, KanbanCard>(
          KanbanFailure.emptyChecklistItemTitle(),
        ),
      );

      final longItemRes = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Задача',
        description: '',
        checklistItems: [(title: ' ${'а' * 201} ', isCompleted: false)],
      );
      expect(
        longItemRes,
        const Left<KanbanFailure, KanbanCard>(
          KanbanFailure.checklistItemTitleTooLong(),
        ),
      );
      verifyZeroInteractions(repository);

      final created = _card(title: 'Задача');
      when(
        () => repository.createCard(
          ownerId: _ownerId,
          boardId: _boardId,
          listId: _listId,
          title: any(named: 'title'),
          description: any(named: 'description'),
          checklistItems: any(named: 'checklistItems'),
        ),
      ).thenAnswer((_) async => Right(created));

      final ok = await service.createCard(
        ownerId: _ownerId,
        boardId: _boardId,
        listId: _listId,
        title: 'Задача',
        description: 'Описание',
        checklistItems: const [
          (title: '  Первый  ', isCompleted: true),
          (title: 'Второй', isCompleted: false),
        ],
      );
      expect(ok, Right<KanbanFailure, KanbanCard>(created));
      final captured =
          verify(
                () => repository.createCard(
                  ownerId: _ownerId,
                  boardId: _boardId,
                  listId: _listId,
                  title: any(named: 'title'),
                  description: any(named: 'description'),
                  checklistItems: captureAny(named: 'checklistItems'),
                ),
              ).captured.single
              as List<ChecklistItemDraft>;
      expect(captured, [
        ChecklistItemDraft(
          title: ChecklistItemTitle('Первый'),
          isCompleted: true,
        ),
        ChecklistItemDraft(title: ChecklistItemTitle('Второй')),
      ]);
    });

    test('reorderChecklistItems форвардит вызов и ошибки', () async {
      when(
        () => repository.reorderChecklistItems(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          targetIndex: 1,
        ),
      ).thenAnswer((_) async => const Right(unit));

      expect(
        await service.reorderChecklistItems(
          ownerId: _ownerId,
          boardId: _boardId,
          cardId: _cardId,
          itemId: itemId,
          targetIndex: 1,
        ),
        const Right<KanbanFailure, Unit>(unit),
      );

      for (final failure in const <KanbanFailure>[
        KanbanFailure.boardNotFound(),
        KanbanFailure.cardNotFound(),
        KanbanFailure.checklistItemNotFound(),
        KanbanFailure.databaseFailure(),
      ]) {
        when(
          () => repository.reorderChecklistItems(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            itemId: itemId,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => Left(failure));

        expect(
          await service.reorderChecklistItems(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            itemId: itemId,
            targetIndex: 0,
          ),
          Left<KanbanFailure, Unit>(failure),
        );
      }
    });
  });
}

Board _board() {
  return Board(
    id: _boardId,
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString('Работа'),
    color: BoardColor.fromTrustedString('#0079BF'),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12),
  );
}

BoardList _list({required String title}) {
  return BoardList(
    id: _listId,
    boardId: _boardId,
    title: ListTitle.fromTrustedString(title),
    position: Position.fromTrustedDouble(1024),
  );
}

KanbanCard _card({required String title, String description = ''}) {
  return KanbanCard(
    id: _cardId,
    listId: _listId,
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(description),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12, 1),
  );
}

final class _MockKanbanRepository extends Mock implements IKanbanRepository;
