import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/database/app_database.dart' as db;
import 'package:trello_clone/core/domain/unique_id.dart';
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
import 'package:trello_clone/features/kanban/infrastructure/kanban_dao.dart';
import 'package:trello_clone/features/kanban/infrastructure/sqlite_kanban_repository.dart';
import 'package:uuid/uuid.dart';

const _ownerId = '11111111-1111-4111-8111-111111111111';
const _otherOwnerId = '22222222-2222-4222-8222-222222222222';
const _missingOwnerId = '33333333-3333-4333-8333-333333333333';
const _owner = UniqueId.fromTrustedString(_ownerId);
const _other = UniqueId.fromTrustedString(_otherOwnerId);

const _board1 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0001';
const _board2 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0002';
const _board3 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0003';
const _board4 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0004';
const _boardForeign = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0009';
const _missingBoard = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaa0fff';

const _listA = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb000a';
const _listB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb000b';
const _listC = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb000c';
const _missingList = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb0fff';

const _cardA = 'cccccccc-cccc-4ccc-8ccc-cccccccc000a';
const _cardB = 'cccccccc-cccc-4ccc-8ccc-cccccccc000b';
const _cardC = 'cccccccc-cccc-4ccc-8ccc-cccccccc000c';

/// Large enough that `position + 1024` does not move the double.
const _hugePosition = 1e20;

late db.AppDatabase database;
late SqliteKanbanRepository repository;
DateTime currentTime = DateTime.utc(2026, 12, 5, 12);
var _databaseClosed = false;

void main() {
  setUp(() async {
    _databaseClosed = false;
    currentTime = DateTime.utc(2026, 12, 5, 12);
    database = db.AppDatabase(NativeDatabase.memory());
    repository = SqliteKanbanRepository(
      kanbanDao: database.kanbanDao,
      clock: () => currentTime,
    );
    await _insertUser(_ownerId);
  });

  tearDown(() async {
    await _closeDatabase();
  });

  group('openspec/specs/kanban/boards.md — Requirement: Список досок', () {
    test('Scenario: Пустой список', () async {
      expect(await _readBoards(), isEmpty);
    });

    test('Scenario: Чужие доски скрыты', () async {
      await _insertUser(_otherOwnerId);
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#0079BF',
        createdAt: 9000,
      );
      final own = await _createBoard(title: 'Своя');

      final events = _Events(repository.watchBoards(_owner));
      addTearDown(events.close);
      expect(_boardIds(_requireRight(await events.next())), [
        own.id.getOrCrash(),
      ]);

      currentTime = DateTime.utc(2026, 12, 6);
      await repository.createBoard(
        ownerId: _other,
        title: BoardTitle('Ещё чужая'),
        color: BoardColor('#D29034'),
      );

      expect(_boardIds(_requireRight(await events.next())), [
        own.id.getOrCrash(),
      ]);
      expect(await _readBoards(), hasLength(1));
      expect((await _readBoards()).single.id, own.id);
    });

    test(
      'сортировка created_at DESC, id ASC, включая одинаковый created_at',
      () async {
        await _insertUser(_otherOwnerId);
        await _insertBoard(
          id: _board4,
          ownerId: _ownerId,
          title: 'Старее',
          colorHex: '#519839',
          createdAt: 1000,
        );
        await _insertBoard(
          id: _boardForeign,
          ownerId: _otherOwnerId,
          title: 'Чужая',
          colorHex: '#B04632',
          createdAt: 9000,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Новее',
          colorHex: '#0079BF',
          createdAt: 3000,
        );
        await _insertBoard(
          id: _board3,
          ownerId: _ownerId,
          title: 'Середина Б',
          colorHex: '#D29034',
          createdAt: 2000,
        );
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Середина А',
          colorHex: '#0079BF',
          createdAt: 2000,
        );

        final boards = await _readBoards();

        expect(_boardIds(boards), [_board2, _board1, _board3, _board4]);
        expect(
          [for (final board in boards) board.createdAt.millisecondsSinceEpoch],
          [3000, 2000, 2000, 1000],
        );
        expect(boards.every((board) => board.createdAt.isUtc), isTrue);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    test('Scenario: Успешное создание', () async {
      currentTime = DateTime.utc(2026, 12, 5, 8);
      final older = await _createBoard(title: 'Старая', colorHex: '#0079BF');

      currentTime = DateTime.utc(2026, 12, 5, 18, 46);
      final created = await _createBoard();
      final row = await _boardRow(created.id.getOrCrash());

      _expectUuidV4(created.id.getOrCrash());
      expect(created.ownerId, _owner);
      expect(created.title.getOrCrash(), 'Работа');
      expect(created.color.getOrCrash(), '#519839');
      expect(created.createdAt.isUtc, isTrue);
      expect(created.createdAt, currentTime);
      expect(row.ownerId, _ownerId);
      expect(row.title, 'Работа');
      expect(row.colorHex, '#519839');
      expect(row.createdAt, currentTime.millisecondsSinceEpoch);
      expect(_boardIds(await _readBoards()), [
        created.id.getOrCrash(),
        older.id.getOrCrash(),
      ]);
      expect(older.createdAt.isBefore(created.createdAt), isTrue);
    });

    test(
      'Scenario: Успешное создание — created_at переводится в UTC',
      () async {
        final local = DateTime(2026, 6, 1, 15, 4, 5);
        repository = SqliteKanbanRepository(
          kanbanDao: database.kanbanDao,
          clock: () => local,
        );

        final board = await _createBoard();
        final row = await _boardRow(board.id.getOrCrash());

        expect(board.createdAt.isUtc, isTrue);
        expect(board.createdAt, local.toUtc());
        expect(row.createdAt, local.toUtc().millisecondsSinceEpoch);
      },
    );

    test(
      'Scenario: Успешное создание — реактивное обновление watchBoards',
      () async {
        final events = _Events(repository.watchBoards(_owner));
        addTearDown(events.close);
        expect(_requireRight(await events.next()), isEmpty);

        currentTime = DateTime.utc(2026, 12, 5, 18);
        final created = await _createBoard();
        final boards = _requireRight(await events.next());

        expect(_boardIds(boards), [created.id.getOrCrash()]);
        expect(boards.single.title.getOrCrash(), 'Работа');
        expect(boards.single.color.getOrCrash(), '#519839');
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Тексты ошибок', () {
    test('databaseFailure при нарушении FK и при закрытой базе', () async {
      final missingOwner = await repository.createBoard(
        ownerId: const UniqueId.fromTrustedString(_missingOwnerId),
        title: BoardTitle('Работа'),
        color: BoardColor('#519839'),
      );
      _expectLeft(missingOwner, const KanbanFailure.databaseFailure());
      expect(await _count('boards'), 0);

      await _closeDatabase();
      final closed = await repository.createBoard(
        ownerId: _owner,
        title: BoardTitle('Работа'),
        color: BoardColor('#519839'),
      );
      _expectLeft(closed, const KanbanFailure.databaseFailure());
    });

    test('databaseFailure в потоке watchBoards', () async {
      final events = _Events(repository.watchBoards(_owner));
      addTearDown(events.close);
      expect(_requireRight(await events.next()), isEmpty);

      await database.customStatement('DROP TABLE boards');
      database.markTablesUpdated({database.boards});

      _expectLeft(await events.next(), const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    test('Scenario: Нет колонок', () async {
      final board = await _createBoard();
      final detail = await _readDetail(board.id);

      expect(detail.board.id, board.id);
      expect(detail.lists, isEmpty);
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    test('Scenario: Первая колонка', () async {
      final board = await _createBoard();
      final created = await _createList(boardId: board.id);
      final rows = await _listsOn(board.id.getOrCrash());
      final detail = await _readDetail(board.id);

      expect(created.title.getOrCrash(), 'Сделать');
      expect(created.boardId, board.id);
      expect(created.position.getOrCrash(), 1024);
      expect(rows, hasLength(1));
      expect(rows.single.id, created.id.getOrCrash());
      expect(rows.single.boardId, board.id.getOrCrash());
      expect(rows.single.title, 'Сделать');
      expect(rows.single.position, 1024);
      expect(detail.lists.single.list.position.getOrCrash(), 1024);
      expect(detail.lists.single.cards, isEmpty);
    });

    test('Scenario: Вторая колонка', () async {
      final board = await _createBoard();
      final first = await _createList(boardId: board.id);
      final second = await _createList(boardId: board.id, title: 'В работе');
      final detail = await _readDetail(board.id);

      expect(first.position.getOrCrash(), 1024);
      expect(second.position.getOrCrash(), 2048);
      expect(detail.lists.map((column) => column.list.id).toList(), [
        first.id,
        second.id,
      ]);
      expect(detail.lists[0].list.position.getOrCrash(), 1024);
      expect(detail.lists[1].list.position.getOrCrash(), 2048);
    });

    test('сортировка колонок position ASC, id ASC, '
        'включая одинаковые позиции', () async {
      final board = await _createBoard();
      final boardId = board.id.getOrCrash();
      await _insertList(
        id: _listA,
        boardId: boardId,
        title: 'A',
        position: 1024,
      );
      await _insertList(
        id: _listC,
        boardId: boardId,
        title: 'C',
        position: 1024,
      );
      await _insertList(
        id: _listB,
        boardId: boardId,
        title: 'B',
        position: 512,
      );

      final detail = await _readDetail(board.id);

      expect(
        detail.lists.map((column) => column.list.id.getOrCrash()).toList(),
        [_listB, _listA, _listC],
      );
      expect(detail.lists.map((column) => column.list.position.getOrCrash()), [
        512,
        1024,
        1024,
      ]);
    });

    test('колонки другой доски не входят в контейнер новой колонки', () async {
      final otherBoard = await _createBoard(title: 'Другая');
      await _insertList(
        id: _listA,
        boardId: otherBoard.id.getOrCrash(),
        title: 'Там',
        position: _hugePosition,
      );
      final board = await _createBoard();
      final created = await _createList(boardId: board.id);

      expect(created.position.getOrCrash(), 1024);
      expect(created.boardId, board.id);
      final otherDetail = await _readDetail(otherBoard.id);
      expect(
        otherDetail.lists.single.list.position.getOrCrash(),
        _hugePosition,
      );
    });
  });

  group('openspec/specs/kanban/lists.md — правила владения', () {
    test('чужая или отсутствующая доска в watchBoard и createList -> '
        'boardNotFound, база не меняется', () async {
      await _insertUser(_otherOwnerId);
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#0079BF',
        createdAt: 50,
      );
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);

      await _expectUnchanged(
        () => _detailEither(missing),
        const KanbanFailure.boardNotFound(),
        reason: 'watchBoard missing',
      );
      await _expectUnchanged(
        () => _detailEither(foreign),
        const KanbanFailure.boardNotFound(),
        reason: 'watchBoard foreign',
      );
      await _expectUnchanged(
        () => repository.createList(
          ownerId: _owner,
          boardId: missing,
          title: ListTitle('Сделать'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'createList missing',
      );
      await _expectUnchanged(
        () => repository.createList(
          ownerId: _owner,
          boardId: foreign,
          title: ListTitle('Сделать'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'createList foreign',
      );
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    test('Scenario: Подтверждение — watchBoard эмитит boardNotFound '
        'после удаления открытой доски', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      await _createCard(boardId: board.id, listId: list.id);

      final events = _Events(
        repository.watchBoard(ownerId: _owner, boardId: board.id),
      );
      addTearDown(events.close);
      final open = _requireRight(await events.next());
      expect(open.lists.single.cards, hasLength(1));

      await (database.delete(
        database.boards,
      )..where((row) => row.id.equals(board.id.getOrCrash()))).go();

      _expectLeft(await events.next(), const KanbanFailure.boardNotFound());
      expect(await _count('boards'), 0);
      expect(await _count('board_lists'), 0);
      expect(await _count('cards'), 0);
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Тексты ошибок', () {
    test('databaseFailure при закрытой базе в createList', () async {
      final board = await _createBoard();
      await _closeDatabase();

      final result = await repository.createList(
        ownerId: _owner,
        boardId: board.id,
        title: ListTitle('Сделать'),
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });

    test('databaseFailure в потоке watchBoard', () async {
      final board = await _createBoard();
      final events = _Events(
        repository.watchBoard(ownerId: _owner, boardId: board.id),
      );
      addTearDown(events.close);
      expect(_requireRight(await events.next()).board.id, board.id);

      await database.customStatement('DROP TABLE board_lists');
      database.markTablesUpdated({database.boardLists});

      _expectLeft(await events.next(), const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban/ordering.md — Requirement: Перенумерация', () {
    test('Scenario: Зазор слишком мал — колонки перенумеровываются '
        'в порядке position ASC, id ASC', () async {
      final board = await _createBoard();
      final boardId = board.id.getOrCrash();
      await _insertList(
        id: _listB,
        boardId: boardId,
        title: 'Первая по позиции',
        position: 100,
      );
      await _insertList(
        id: _listA,
        boardId: boardId,
        title: 'Последняя по позиции',
        position: _hugePosition,
      );

      final created = await _createList(boardId: board.id, title: 'Новая');
      final detail = await _readDetail(board.id);

      expect(created.position.getOrCrash(), 3072);
      expect(
        detail.lists.map((column) => column.list.id.getOrCrash()).toList(),
        [_listB, _listA, created.id.getOrCrash()],
      );
      expect(detail.lists.map((column) => column.list.position.getOrCrash()), [
        1024,
        2048,
        3072,
      ]);
    });

    test('Scenario: Зазор слишком мал — сбой транзакции оставляет '
        'прежний порядок колонок', () async {
      final board = await _createBoard();
      final boardId = board.id.getOrCrash();
      await _insertList(
        id: _listB,
        boardId: boardId,
        title: 'Первая по позиции',
        position: 100,
      );
      await _insertList(
        id: _listA,
        boardId: boardId,
        title: 'Последняя по позиции',
        position: _hugePosition,
      );
      repository = SqliteKanbanRepository(
        kanbanDao: _FailingInsertDao(database),
        clock: () => currentTime,
      );

      final result = await repository.createList(
        ownerId: _owner,
        boardId: board.id,
        title: ListTitle('Новая'),
      );
      final rows = await _listsOn(boardId);

      _expectLeft(result, const KanbanFailure.databaseFailure());
      expect(await _count('board_lists'), 2);
      expect(
        [for (final row in rows) (row.id, row.position, row.title)],
        [
          (_listB, 100.0, 'Первая по позиции'),
          (_listA, _hugePosition, 'Последняя по позиции'),
        ],
      );
    });

    test('Scenario: Зазор слишком мал — карточки перенумеровываются '
        'в порядке position ASC, id ASC', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final listId = list.id.getOrCrash();
      await _insertCard(
        id: _cardB,
        listId: listId,
        title: 'B',
        description: '',
        position: 100,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardA,
        listId: listId,
        title: 'A',
        description: 'keep',
        position: _hugePosition,
        createdAt: 2,
      );

      final created = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Новая',
      );
      final cards = (await _readDetail(board.id)).lists.single.cards;

      expect(created.position.getOrCrash(), 3072);
      expect(cards.map((card) => card.id.getOrCrash()).toList(), [
        _cardB,
        _cardA,
        created.id.getOrCrash(),
      ]);
      expect(cards.map((card) => card.position.getOrCrash()).toList(), [
        1024,
        2048,
        3072,
      ]);
      expect(cards[1].description.getOrCrash(), 'keep');
      expect(cards[1].title.getOrCrash(), 'A');
    });

    test('Scenario: Зазор слишком мал — сбой транзакции оставляет '
        'прежний порядок карточек', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final listId = list.id.getOrCrash();
      await _insertCard(
        id: _cardB,
        listId: listId,
        title: 'B',
        description: '',
        position: 100,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardA,
        listId: listId,
        title: 'A',
        description: 'keep',
        position: _hugePosition,
        createdAt: 2,
      );
      repository = SqliteKanbanRepository(
        kanbanDao: _FailingInsertDao(database),
        clock: () => currentTime,
      );

      final result = await repository.createCard(
        ownerId: _owner,
        boardId: board.id,
        listId: list.id,
        title: CardTitle('Новая'),
        description: CardDescription(''),
      );
      final rows = await _cardsIn(listId);

      _expectLeft(result, const KanbanFailure.databaseFailure());
      expect(await _count('cards'), 2);
      expect(
        [
          for (final row in rows)
            (row.id, row.position, row.description, row.title),
        ],
        [(_cardB, 100.0, '', 'B'), (_cardA, _hugePosition, 'keep', 'A')],
      );
    });
  });

  group(
    'openspec/specs/kanban/cards.md — Requirement: Название и описание',
    () {
      test('Scenario: Пустое описание', () async {
        final board = await _createBoard();
        final list = await _createList(boardId: board.id);
        final card = await _createCard(boardId: board.id, listId: list.id);
        final row = await _cardRow(card.id.getOrCrash());

        expect(card.description.getOrCrash(), '');
        expect(row.description, '');
        expect(row.title, 'Позвонить');
      });

      test(
        'внутренние переводы строк описания сохраняются без искажений',
        () async {
          const description = 'Первая строка\nВторая строка\n  с отступом';
          final board = await _createBoard();
          final list = await _createList(boardId: board.id);
          final card = await _createCard(
            boardId: board.id,
            listId: list.id,
            description: description,
          );
          final detail = await _readDetail(board.id);
          final row = await _cardRow(card.id.getOrCrash());

          expect(card.description.getOrCrash(), description);
          expect(
            detail.lists.single.cards.single.description.getOrCrash(),
            description,
          );
          expect(row.description, description);
        },
      );
    },
  );

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    test('Scenario: Первая карточка колонки', () async {
      currentTime = DateTime.utc(2026, 12, 5, 18, 46, 2);
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final card = await _createCard(boardId: board.id, listId: list.id);
      final row = await _cardRow(card.id.getOrCrash());
      final detail = await _readDetail(board.id);

      _expectUuidV4(card.id.getOrCrash());
      expect(card.listId, list.id);
      expect(card.title.getOrCrash(), 'Позвонить');
      expect(card.description.getOrCrash(), '');
      expect(card.position.getOrCrash(), 1024);
      expect(card.createdAt.isUtc, isTrue);
      expect(card.createdAt, currentTime);
      expect(row.listId, list.id.getOrCrash());
      expect(row.title, 'Позвонить');
      expect(row.description, '');
      expect(row.position, 1024);
      expect(row.createdAt, currentTime.millisecondsSinceEpoch);
      expect(detail.lists.single.cards.single.id, card.id);
    });

    test('Scenario: Вторая карточка', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final first = await _createCard(boardId: board.id, listId: list.id);
      final second = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Написать',
      );
      final cards = (await _readDetail(board.id)).lists.single.cards;

      expect(first.position.getOrCrash(), 1024);
      expect(second.position.getOrCrash(), 2048);
      expect(cards.map((card) => card.id).toList(), [first.id, second.id]);
      expect(cards[0].position.getOrCrash(), 1024);
      expect(cards[1].position.getOrCrash(), 2048);
    });

    test('сортировка карточек position ASC, id ASC, '
        'включая одинаковые позиции', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final listId = list.id.getOrCrash();
      await _insertCard(
        id: _cardA,
        listId: listId,
        title: 'A',
        description: '',
        position: 2048,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardC,
        listId: listId,
        title: 'C',
        description: '',
        position: 2048,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardB,
        listId: listId,
        title: 'B',
        description: '',
        position: 1024,
        createdAt: 3,
      );

      final cards = (await _readDetail(board.id)).lists.single.cards;

      expect(cards.map((card) => card.id.getOrCrash()).toList(), [
        _cardB,
        _cardA,
        _cardC,
      ]);
      expect(cards.map((card) => card.position.getOrCrash()).toList(), [
        1024,
        2048,
        2048,
      ]);
    });

    test(
      'карточки распределяются по своим колонкам, пустые колонки остаются',
      () async {
        final board = await _createBoard();
        final first = await _createList(boardId: board.id);
        final empty = await _createList(boardId: board.id, title: 'Пусто');
        final third = await _createList(boardId: board.id, title: 'Готово');
        final top = await _createCard(
          boardId: board.id,
          listId: first.id,
          title: 'Первая',
        );
        final bottom = await _createCard(
          boardId: board.id,
          listId: first.id,
          title: 'Вторая',
        );
        final done = await _createCard(
          boardId: board.id,
          listId: third.id,
          title: 'Готово',
        );
        final detail = await _readDetail(board.id);

        expect(detail.lists.map((column) => column.list.id).toList(), [
          first.id,
          empty.id,
          third.id,
        ]);
        expect(
          detail.lists.map((column) => column.list.position.getOrCrash()),
          [1024, 2048, 3072],
        );
        expect(detail.lists[0].cards.map((card) => card.id).toList(), [
          top.id,
          bottom.id,
        ]);
        expect(detail.lists[1].cards, isEmpty);
        expect(detail.lists[2].cards.map((card) => card.id).toList(), [
          done.id,
        ]);
      },
    );

    test(
      'карточки другой колонки не входят в контейнер новой карточки',
      () async {
        final board = await _createBoard();
        final target = await _createList(boardId: board.id, title: 'Цель');
        final other = await _createList(boardId: board.id, title: 'Другая');
        await _insertCard(
          id: _cardA,
          listId: other.id.getOrCrash(),
          title: 'Чужая',
          description: 'stay',
          position: _hugePosition,
          createdAt: 1,
        );

        final created = await _createCard(boardId: board.id, listId: target.id);
        final detail = await _readDetail(board.id);

        expect(created.position.getOrCrash(), 1024);
        expect(created.listId, target.id);
        final targetCards = detail.lists
            .singleWhere((column) => column.list.id == target.id)
            .cards;
        final otherCards = detail.lists
            .singleWhere((column) => column.list.id == other.id)
            .cards;
        expect(targetCards.single.position.getOrCrash(), 1024);
        expect(otherCards.single.position.getOrCrash(), _hugePosition);
        expect(otherCards.single.description.getOrCrash(), 'stay');
      },
    );

    test(
      'реактивное обновление watchBoard при добавлении колонки и карточки',
      () async {
        final board = await _createBoard();
        final events = _Events(
          repository.watchBoard(ownerId: _owner, boardId: board.id),
        );
        addTearDown(events.close);
        expect(_requireRight(await events.next()).lists, isEmpty);

        final list = await _createList(boardId: board.id);
        final withList = _requireRight(await events.next());
        expect(withList.lists, hasLength(1));
        expect(withList.lists.single.list.id, list.id);
        expect(withList.lists.single.cards, isEmpty);

        final card = await _createCard(boardId: board.id, listId: list.id);
        final withCard = _requireRight(await events.next());
        expect(withCard.lists.single.cards, hasLength(1));
        expect(withCard.lists.single.cards.single.id, card.id);
        expect(
          withCard.lists.single.cards.single.title.getOrCrash(),
          'Позвонить',
        );
      },
    );
  });

  group('openspec/specs/kanban/cards.md — правила владения', () {
    test('матрица владения createCard: boardNotFound и listNotFound, '
        'база не меняется', () async {
      await _insertUser(_otherOwnerId);
      final ownBoard = await _createBoard(title: 'Своя');
      final ownList = await _createList(
        boardId: ownBoard.id,
        title: 'Своя колонка',
      );
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#0079BF',
        createdAt: 40,
      );
      await _insertList(
        id: _listA,
        boardId: _boardForeign,
        title: 'Чужая колонка',
        position: 1024,
      );
      final secondBoard = await _createBoard(title: 'Вторая');
      final secondList = await _createList(
        boardId: secondBoard.id,
        title: 'Там',
      );
      const missingBoard = UniqueId.fromTrustedString(_missingBoard);
      const foreignBoard = UniqueId.fromTrustedString(_boardForeign);
      const missingList = UniqueId.fromTrustedString(_missingList);

      await _expectUnchanged(
        () => repository.createCard(
          ownerId: _owner,
          boardId: missingBoard,
          listId: ownList.id,
          title: CardTitle('Позвонить'),
          description: CardDescription(''),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.createCard(
          ownerId: _owner,
          boardId: foreignBoard,
          listId: const UniqueId.fromTrustedString(_listA),
          title: CardTitle('Позвонить'),
          description: CardDescription(''),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board, even with its own list',
      );
      await _expectUnchanged(
        () => repository.createCard(
          ownerId: _owner,
          boardId: ownBoard.id,
          listId: missingList,
          title: CardTitle('Позвонить'),
          description: CardDescription(''),
        ),
        const KanbanFailure.listNotFound(),
        reason: 'missing list',
      );
      await _expectUnchanged(
        () => repository.createCard(
          ownerId: _owner,
          boardId: ownBoard.id,
          listId: secondList.id,
          title: CardTitle('Позвонить'),
          description: CardDescription(''),
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on another board of the same user',
      );
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Тексты ошибок', () {
    test('databaseFailure при ошибке БД в createCard', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      await database.customStatement('DROP TABLE cards');

      final result = await repository.createCard(
        ownerId: _owner,
        boardId: board.id,
        listId: list.id,
        title: CardTitle('Позвонить'),
        description: CardDescription(''),
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
      expect(await _count('board_lists'), 1);
    });
  });
}

Future<void> _closeDatabase() async {
  if (_databaseClosed) {
    return;
  }
  _databaseClosed = true;
  await database.close();
}

Future<void> _insertUser(String id) {
  return database
      .into(database.users)
      .insert(
        db.UsersCompanion.insert(
          id: id,
          email: '$id@example.com',
          passwordHash: 'hash',
          createdAt: 1,
        ),
      );
}

Future<void> _insertBoard({
  required String id,
  required String ownerId,
  required String title,
  required String colorHex,
  required int createdAt,
}) {
  return database
      .into(database.boards)
      .insert(
        db.BoardsCompanion.insert(
          id: id,
          ownerId: ownerId,
          title: title,
          colorHex: colorHex,
          createdAt: createdAt,
        ),
      );
}

Future<void> _insertList({
  required String id,
  required String boardId,
  required String title,
  required double position,
}) {
  return database
      .into(database.boardLists)
      .insert(
        db.BoardListsCompanion.insert(
          id: id,
          boardId: boardId,
          title: title,
          position: position,
        ),
      );
}

Future<void> _insertCard({
  required String id,
  required String listId,
  required String title,
  required String description,
  required double position,
  required int createdAt,
}) {
  return database
      .into(database.cards)
      .insert(
        db.CardsCompanion.insert(
          id: id,
          listId: listId,
          title: title,
          description: Value(description),
          position: position,
          createdAt: createdAt,
        ),
      );
}

Future<Board> _createBoard({
  String title = 'Работа',
  String colorHex = '#519839',
}) {
  return _right(
    repository.createBoard(
      ownerId: _owner,
      title: BoardTitle(title),
      color: BoardColor(colorHex),
    ),
  );
}

Future<BoardList> _createList({
  required UniqueId boardId,
  String title = 'Сделать',
}) {
  return _right(
    repository.createList(
      ownerId: _owner,
      boardId: boardId,
      title: ListTitle(title),
    ),
  );
}

Future<KanbanCard> _createCard({
  required UniqueId boardId,
  required UniqueId listId,
  String title = 'Позвонить',
  String description = '',
}) {
  return _right(
    repository.createCard(
      ownerId: _owner,
      boardId: boardId,
      listId: listId,
      title: CardTitle(title),
      description: CardDescription(description),
    ),
  );
}

Future<List<Board>> _readBoards() {
  return repository
      .watchBoards(_owner)
      .first
      .timeout(const Duration(seconds: 5))
      .then(_requireRight);
}

Future<BoardDetail> _readDetail(UniqueId boardId) {
  return _detailEither(boardId).then(_requireRight);
}

Future<Either<KanbanFailure, BoardDetail>> _detailEither(UniqueId boardId) {
  return repository
      .watchBoard(ownerId: _owner, boardId: boardId)
      .first
      .timeout(const Duration(seconds: 5));
}

Future<db.Board> _boardRow(String id) {
  return (database.select(
    database.boards,
  )..where((row) => row.id.equals(id))).getSingle();
}

Future<db.Card> _cardRow(String id) {
  return (database.select(
    database.cards,
  )..where((row) => row.id.equals(id))).getSingle();
}

Future<List<db.BoardList>> _listsOn(String boardId) {
  return (database.select(database.boardLists)
        ..where((row) => row.boardId.equals(boardId))
        ..orderBy([
          (row) => OrderingTerm(expression: row.position),
          (row) => OrderingTerm(expression: row.id),
        ]))
      .get();
}

Future<List<db.Card>> _cardsIn(String listId) {
  return (database.select(database.cards)
        ..where((row) => row.listId.equals(listId))
        ..orderBy([
          (row) => OrderingTerm(expression: row.position),
          (row) => OrderingTerm(expression: row.id),
        ]))
      .get();
}

Future<int> _count(String table) async {
  final sql = switch (table) {
    'boards' => 'SELECT COUNT(*) AS c FROM boards',
    'board_lists' => 'SELECT COUNT(*) AS c FROM board_lists',
    'cards' => 'SELECT COUNT(*) AS c FROM cards',
    _ => throw ArgumentError.value(table, 'table'),
  };
  final row = await database.customSelect(sql).getSingle();
  return row.read<int>('c');
}

Future<String> _dump() async {
  final boards = await (database.select(
    database.boards,
  )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
  final lists = await (database.select(
    database.boardLists,
  )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
  final cards = await (database.select(
    database.cards,
  )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
  final buffer = StringBuffer();
  for (final row in boards) {
    buffer.writeln(
      'b|${row.id}|${row.ownerId}|${row.title}|${row.colorHex}|'
      '${row.createdAt}',
    );
  }
  for (final row in lists) {
    buffer.writeln('l|${row.id}|${row.boardId}|${row.title}|${row.position}');
  }
  for (final row in cards) {
    buffer.writeln(
      'c|${row.id}|${row.listId}|${row.title}|${row.description}|'
      '${row.position}|${row.createdAt}',
    );
  }
  return buffer.toString();
}

Future<void> _expectUnchanged<T>(
  Future<Either<KanbanFailure, T>> Function() action,
  KanbanFailure failure, {
  required String reason,
}) async {
  final before = await _dump();
  _expectLeft(await action(), failure);
  expect(await _dump(), before, reason: reason);
}

T _requireRight<T>(Either<KanbanFailure, T> either) {
  return either.fold(
    (failure) => fail('expected Right, got $failure'),
    (value) => value,
  );
}

Future<T> _right<T>(Future<Either<KanbanFailure, T>> future) {
  return future.then(_requireRight);
}

void _expectLeft<T>(Either<KanbanFailure, T> either, KanbanFailure failure) {
  expect(either, Left<KanbanFailure, T>(failure));
}

List<String> _boardIds(List<Board> boards) {
  return [for (final board in boards) board.id.getOrCrash()];
}

void _expectUuidV4(String value) {
  expect(value.length, 36);
  expect(Uuid.isValidUUID(fromString: value), isTrue);
  expect(value[14], '4');
  expect('89ab'.contains(value[19]), isTrue);
}

final class _Events<T> {
  new(Stream<T> stream) {
    _subscription = stream.listen(
      (event) {
        if (_waiters.isEmpty) {
          _queued.add(event);
          return;
        }
        _waiters.removeAt(0).complete(event);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_waiters.isEmpty) {
          _errors.add((error, stackTrace));
          return;
        }
        _waiters.removeAt(0).completeError(error, stackTrace);
      },
    );
  }

  final _queued = <T>[];
  final _errors = <(Object, StackTrace)>[];
  final _waiters = <Completer<T>>[];
  late final StreamSubscription<T> _subscription;

  Future<T> next() {
    if (_errors.isNotEmpty) {
      final error = _errors.removeAt(0);
      return Future<T>.error(error.$1, error.$2);
    }
    if (_queued.isNotEmpty) {
      return Future<T>.syncValue(_queued.removeAt(0));
    }
    final completer = Completer<T>();
    _waiters.add(completer);
    return completer.future.timeout(const Duration(seconds: 5));
  }

  Future<void> close() => _subscription.cancel();
}

final class _FailingInsertDao extends KanbanDao {
  new(super.attachedDatabase);

  @override
  Future<void> insertList(db.BoardListsCompanion entry) {
    throw StateError('insertList failed');
  }

  @override
  Future<void> insertCard(db.CardsCompanion entry) {
    throw StateError('insertCard failed');
  }
}
