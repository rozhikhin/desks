import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/i_kanban_repository.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';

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

void main() {
  late _MockKanbanRepository repository;
  late BoardDetailService service;

  setUpAll(() {
    registerFallbackValue(ListTitle.fromTrustedString('fallback'));
    registerFallbackValue(CardTitle.fromTrustedString('fallback'));
    registerFallbackValue(CardDescription.fromTrustedString(''));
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
}

Board _board() {
  return Board(
    id: _boardId,
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString('Работа'),
    color: BoardColor.fromTrustedString('#0079BF'),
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
