import 'dart:async';

import 'package:desks/core/database/app_database.dart' as db;
import 'package:desks/core/domain/unique_id.dart';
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
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/infrastructure/kanban_dao.dart';
import 'package:desks/features/kanban/infrastructure/sqlite_kanban_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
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
const _listD = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb000d';
const _listE = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb000e';
const _missingList = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbb0fff';

const _cardA = 'cccccccc-cccc-4ccc-8ccc-cccccccc000a';
const _cardB = 'cccccccc-cccc-4ccc-8ccc-cccccccc000b';
const _cardC = 'cccccccc-cccc-4ccc-8ccc-cccccccc000c';
const _cardD = 'cccccccc-cccc-4ccc-8ccc-cccccccc000d';
const _cardE = 'cccccccc-cccc-4ccc-8ccc-cccccccc000e';

const _listAId = UniqueId.fromTrustedString(_listA);
const _listBId = UniqueId.fromTrustedString(_listB);
const _listCId = UniqueId.fromTrustedString(_listC);
const _listDId = UniqueId.fromTrustedString(_listD);
const _cardAId = UniqueId.fromTrustedString(_cardA);
const _cardCId = UniqueId.fromTrustedString(_cardC);
const _cardDId = UniqueId.fromTrustedString(_cardD);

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
      'сортировка position ASC, id ASC, включая одинаковую позицию',
      () async {
        await _insertUser(_otherOwnerId);
        await _insertBoard(
          id: _board4,
          ownerId: _ownerId,
          title: 'Четвёртая',
          colorHex: '#519839',
          position: 3072,
          createdAt: 4000,
        );
        await _insertBoard(
          id: _boardForeign,
          ownerId: _otherOwnerId,
          title: 'Чужая',
          colorHex: '#B04632',
          position: 100,
          createdAt: 9000,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Первая',
          colorHex: '#0079BF',
          position: 1024,
          createdAt: 1000,
        );
        await _insertBoard(
          id: _board3,
          ownerId: _ownerId,
          title: 'Середина Б',
          colorHex: '#D29034',
          position: 2048,
          createdAt: 3000,
        );
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Середина А',
          colorHex: '#0079BF',
          position: 2048,
          createdAt: 2000,
        );

        final boards = await _readBoards();

        expect(_boardIds(boards), [_board2, _board1, _board3, _board4]);
        expect(
          [for (final board in boards) board.position.getOrCrash()],
          [1024.0, 2048.0, 2048.0, 3072.0],
        );
        expect(boards.every((board) => board.createdAt.isUtc), isTrue);
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    test('Scenario: Успешное создание', () async {
      currentTime = DateTime.utc(2026, 12, 5, 8);
      final older = await _createBoard(title: 'Старая', colorHex: '#0079BF');
      expect(older.position.getOrCrash(), 1024.0);

      currentTime = DateTime.utc(2026, 12, 5, 18, 46);
      final created = await _createBoard();
      final row = await _boardRow(created.id.getOrCrash());

      _expectUuidV4(created.id.getOrCrash());
      expect(created.ownerId, _owner);
      expect(created.title.getOrCrash(), 'Работа');
      expect(created.color.getOrCrash(), '#519839');
      expect(created.position.getOrCrash(), 512.0);
      expect(created.createdAt.isUtc, isTrue);
      expect(created.createdAt, currentTime);
      expect(row.ownerId, _ownerId);
      expect(row.title, 'Работа');
      expect(row.colorHex, '#519839');
      expect(row.position, 512.0);
      expect(row.createdAt, currentTime.millisecondsSinceEpoch);
      expect(_boardIds(await _readBoards()), [
        created.id.getOrCrash(),
        older.id.getOrCrash(),
      ]);
      expect(older.createdAt.isBefore(created.createdAt), isTrue);
    });

    test(
      'вставка новой доски в начало при малом зазоре (< 0.002) '
      'перенумеровывает доски владельца, не затрагивая чужие доски',
      () async {
        await _insertUser(_otherOwnerId);
        await _insertBoard(
          id: _boardForeign,
          ownerId: _otherOwnerId,
          title: 'Чужая',
          colorHex: '#B04632',
          position: 0.0005,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Первая',
          colorHex: '#0079BF',
          position: 0.001,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Вторая',
          colorHex: '#519839',
          position: 2048,
          createdAt: 200,
        );

        final created = await _createBoard(title: 'Новая');

        expect(created.position.getOrCrash(), 512.0);
        final boards = await _readBoards();
        expect(_boardIds(boards), [created.id.getOrCrash(), _board1, _board2]);
        expect(
          [for (final b in boards) b.position.getOrCrash()],
          [512.0, 1024.0, 2048.0],
        );
        expect((await _boardRow(_boardForeign)).position, 0.0005);
      },
    );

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

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    test('Scenario: Успешное переименование', () async {
      await _insertBoard(
        id: _board1,
        ownerId: _ownerId,
        title: 'Старее',
        colorHex: '#0079BF',
        createdAt: 1000,
      );
      currentTime = DateTime.utc(2026, 6, 1, 12);
      final board = await _createBoard();
      final createdAt = board.createdAt;
      final list = await _createList(boardId: board.id);
      final card = await _createCard(boardId: board.id, listId: list.id);
      currentTime = DateTime.utc(2026, 12, 1, 12);
      final newer = await _createBoard(title: 'Новее', colorHex: '#D29034');

      final boardEvents = _Events(repository.watchBoards(_owner));
      addTearDown(boardEvents.close);
      final detailEvents = _Events(
        repository.watchBoard(ownerId: _owner, boardId: board.id),
      );
      addTearDown(detailEvents.close);
      expect(_boardIds(_requireRight(await boardEvents.next())), [
        newer.id.getOrCrash(),
        board.id.getOrCrash(),
        _board1,
      ]);
      expect(
        _requireRight(await detailEvents.next()).board.title.getOrCrash(),
        'Работа',
      );

      currentTime = DateTime.utc(2027);
      final result = await repository.renameBoard(
        ownerId: _owner,
        boardId: board.id,
        title: BoardTitle('Дом'),
      );
      final row = await _boardRow(board.id.getOrCrash());
      final older = await _boardRow(_board1);
      final listRow = await _listRow(list.id.getOrCrash());
      final cardRow = await _cardRow(card.id.getOrCrash());

      _expectUnit(result);
      expect(row.title, 'Дом');
      expect(row.ownerId, _ownerId);
      expect(row.colorHex, '#519839');
      expect(row.createdAt, createdAt.millisecondsSinceEpoch);
      expect(older.title, 'Старее');
      expect(older.colorHex, '#0079BF');
      expect(older.createdAt, 1000);
      expect(listRow.title, 'Сделать');
      expect(listRow.boardId, board.id.getOrCrash());
      expect(cardRow.title, 'Позвонить');
      expect(cardRow.listId, list.id.getOrCrash());

      final boards = _requireRight(await boardEvents.next());
      expect(_boardIds(boards), [
        newer.id.getOrCrash(),
        board.id.getOrCrash(),
        _board1,
      ]);
      expect(boards.map((item) => item.title.getOrCrash()).toList(), [
        'Новее',
        'Дом',
        'Старее',
      ]);
      expect(boards[1].color.getOrCrash(), '#519839');
      expect(boards[1].ownerId, _owner);
      expect(boards[1].createdAt, createdAt);
      expect(boards[0].color.getOrCrash(), '#D29034');
      expect(boards[2].createdAt.millisecondsSinceEpoch, 1000);

      final detail = _requireRight(await detailEvents.next());
      expect(detail.board.title.getOrCrash(), 'Дом');
      expect(detail.board.color.getOrCrash(), '#519839');
      expect(detail.board.ownerId, _owner);
      expect(detail.board.createdAt, createdAt);
      expect(detail.lists.single.list.id, list.id);
      expect(detail.lists.single.cards.single.id, card.id);
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'чужая строка не меняется', () async {
      await _insertUser(_otherOwnerId);
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#0079BF',
        createdAt: 50,
      );
      await _createBoard(title: 'Своя');
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);

      await _expectUnchanged(
        () => repository.renameBoard(
          ownerId: _owner,
          boardId: missing,
          title: BoardTitle('Дом'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.renameBoard(
          ownerId: _owner,
          boardId: foreign,
          title: BoardTitle('Дом'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    test('Scenario: Подтверждение — каскад удаляет доску, колонки и карточки, '
        'другая доска не затронута', () async {
      final doomed = await _createBoard();
      final first = await _createList(boardId: doomed.id);
      final second = await _createList(boardId: doomed.id, title: 'Готово');
      await _createCard(boardId: doomed.id, listId: first.id, title: 'Первая');
      await _createCard(
        boardId: doomed.id,
        listId: second.id,
        title: 'Вторая',
        description: 'текст',
      );
      final kept = await _createBoard(title: 'Дом', colorHex: '#0079BF');
      final keptList = await _createList(boardId: kept.id, title: 'Идеи');
      final keptCard = await _createCard(
        boardId: kept.id,
        listId: keptList.id,
        title: 'Оставить',
        description: 'рядом',
      );

      final events = _Events(
        repository.watchBoard(ownerId: _owner, boardId: doomed.id),
      );
      addTearDown(events.close);
      expect(_requireRight(await events.next()).lists, hasLength(2));

      final result = await repository.deleteBoard(
        ownerId: _owner,
        boardId: doomed.id,
      );
      final keptBoard = await _boardRow(kept.id.getOrCrash());
      final keptListRow = await _listRow(keptList.id.getOrCrash());
      final keptCardRow = await _cardRow(keptCard.id.getOrCrash());

      _expectUnit(result);
      expect(await _rawIds('boards'), [kept.id.getOrCrash()]);
      expect(await _rawIds('board_lists'), [keptList.id.getOrCrash()]);
      expect(await _rawIds('cards'), [keptCard.id.getOrCrash()]);
      expect(keptBoard.ownerId, _ownerId);
      expect(keptBoard.title, 'Дом');
      expect(keptBoard.colorHex, '#0079BF');
      expect(keptBoard.createdAt, kept.createdAt.millisecondsSinceEpoch);
      expect(keptListRow.boardId, kept.id.getOrCrash());
      expect(keptListRow.title, 'Идеи');
      expect(keptListRow.position, keptList.position.getOrCrash());
      expect(keptCardRow.listId, keptList.id.getOrCrash());
      expect(keptCardRow.title, 'Оставить');
      expect(keptCardRow.description, 'рядом');
      expect(keptCardRow.position, keptCard.position.getOrCrash());
      expect(keptCardRow.createdAt, keptCard.createdAt.millisecondsSinceEpoch);
      _expectLeft(await events.next(), const KanbanFailure.boardNotFound());
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'чужая доска и её колонки и карточки остаются', () async {
      await _insertUser(_otherOwnerId);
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
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'Чужая',
        description: 'stay',
        position: 1024,
        createdAt: 5,
      );
      await _createBoard(title: 'Своя');
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);

      await _expectUnchanged(
        () => repository.deleteBoard(ownerId: _owner, boardId: missing),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.deleteBoard(ownerId: _owner, boardId: foreign),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Тексты ошибок', () {
    test('renameBoard — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      await _closeDatabase();

      final result = await repository.renameBoard(
        ownerId: _owner,
        boardId: board.id,
        title: BoardTitle('Дом'),
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });

    test('deleteBoard — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      await _closeDatabase();

      final result = await repository.deleteBoard(
        ownerId: _owner,
        boardId: board.id,
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Переименование', () {
    test('Scenario: Успешное переименование', () async {
      final board = await _createBoard();
      final kept = await _createList(boardId: board.id, title: 'Готово');
      final list = await _createList(boardId: board.id);
      final card = await _createCard(
        boardId: board.id,
        listId: list.id,
        description: 'До пятницы',
      );

      final result = await repository.renameList(
        ownerId: _owner,
        boardId: board.id,
        listId: list.id,
        title: ListTitle('В работе'),
      );
      final renamed = await _listRow(list.id.getOrCrash());
      final untouched = await _listRow(kept.id.getOrCrash());
      final cardRow = await _cardRow(card.id.getOrCrash());
      final detail = await _readDetail(board.id);
      final column = detail.lists.singleWhere(
        (item) => item.list.id == list.id,
      );

      _expectUnit(result);
      expect(renamed.title, 'В работе');
      expect(renamed.boardId, board.id.getOrCrash());
      expect(renamed.position, list.position.getOrCrash());
      expect(untouched.title, 'Готово');
      expect(untouched.boardId, board.id.getOrCrash());
      expect(untouched.position, kept.position.getOrCrash());
      expect(cardRow.listId, list.id.getOrCrash());
      expect(cardRow.title, 'Позвонить');
      expect(cardRow.description, 'До пятницы');
      expect(cardRow.position, card.position.getOrCrash());
      expect(column.list.title.getOrCrash(), 'В работе');
      expect(column.list.position.getOrCrash(), list.position.getOrCrash());
      expect(column.cards.single.id, card.id);
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);
      const foreignList = UniqueId.fromTrustedString(_listA);

      await _expectUnchanged(
        () => repository.renameList(
          ownerId: _owner,
          boardId: missing,
          listId: graph.ownList.id,
          title: ListTitle('В работе'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.renameList(
          ownerId: _owner,
          boardId: foreign,
          listId: foreignList,
          title: ListTitle('В работе'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('Scenario: Колонка другой доски — база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingList);
      const foreignList = UniqueId.fromTrustedString(_listA);

      await _expectUnchanged(
        () => repository.renameList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: missing,
          title: ListTitle('В работе'),
        ),
        const KanbanFailure.listNotFound(),
        reason: 'missing list',
      );
      await _expectUnchanged(
        () => repository.renameList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: graph.secondList.id,
          title: ListTitle('В работе'),
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.renameList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: foreignList,
          title: ListTitle('В работе'),
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on a foreign board',
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Удаление', () {
    test('Scenario: Подтверждение удаляет карточки — '
        'позиции соседних колонок не пересчитываются', () async {
      final board = await _createBoard();
      final left = await _createList(boardId: board.id, title: 'Слева');
      final middle = await _createList(boardId: board.id, title: 'Середина');
      final right = await _createList(boardId: board.id, title: 'Справа');
      await _createCard(boardId: board.id, listId: middle.id, title: 'Первая');
      await _createCard(boardId: board.id, listId: middle.id, title: 'Вторая');
      final keptCard = await _createCard(
        boardId: board.id,
        listId: left.id,
        title: 'Оставить',
      );

      expect(left.position.getOrCrash(), 1024);
      expect(middle.position.getOrCrash(), 2048);
      expect(right.position.getOrCrash(), 3072);

      final result = await repository.deleteList(
        ownerId: _owner,
        boardId: board.id,
        listId: middle.id,
      );
      final lists = await _listsOn(board.id.getOrCrash());
      final leftCards = await _cardsIn(left.id.getOrCrash());

      _expectUnit(result);
      expect(await _count('boards'), 1);
      expect(await _count('board_lists'), 2);
      expect(await _count('cards'), 1);
      expect(
        await _rawIds('board_lists'),
        unorderedEquals([left.id.getOrCrash(), right.id.getOrCrash()]),
      );
      expect(await _rawIds('cards'), [keptCard.id.getOrCrash()]);
      expect(
        [for (final row in lists) (row.id, row.position, row.title)],
        [
          (left.id.getOrCrash(), 1024.0, 'Слева'),
          (right.id.getOrCrash(), 3072.0, 'Справа'),
        ],
      );
      expect(leftCards.single.position, keptCard.position.getOrCrash());
      expect(leftCards.single.title, 'Оставить');
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);
      const foreignList = UniqueId.fromTrustedString(_listA);

      await _expectUnchanged(
        () => repository.deleteList(
          ownerId: _owner,
          boardId: missing,
          listId: graph.ownList.id,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.deleteList(
          ownerId: _owner,
          boardId: foreign,
          listId: foreignList,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('Scenario: Колонка другой доски — чужая колонка и её карточки '
        'целы', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingList);
      const foreignList = UniqueId.fromTrustedString(_listA);

      await _expectUnchanged(
        () => repository.deleteList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: missing,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'missing list',
      );
      await _expectUnchanged(
        () => repository.deleteList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: graph.secondList.id,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.deleteList(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: foreignList,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on a foreign board',
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Тексты ошибок', () {
    test('renameList — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      await _closeDatabase();

      final result = await repository.renameList(
        ownerId: _owner,
        boardId: board.id,
        listId: list.id,
        title: ListTitle('В работе'),
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });

    test('deleteList — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      await _closeDatabase();

      final result = await repository.deleteList(
        ownerId: _owner,
        boardId: board.id,
        listId: list.id,
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });
  });

  group(
    'openspec/specs/kanban/cards.md — Requirement: Название и описание',
    () {
      test('внутренние переводы строк описания сохраняются через updateCard, '
          'list_id, position и created_at прежние', () async {
        final board = await _createBoard();
        final list = await _createList(boardId: board.id);
        currentTime = DateTime.utc(2026, 8);
        final card = await _createCard(
          boardId: board.id,
          listId: list.id,
          description: 'было',
        );
        final createdAt = card.createdAt.millisecondsSinceEpoch;
        currentTime = DateTime.utc(2027);

        final result = await repository.updateCard(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: CardTitle('  Заголовок  '),
          description: CardDescription('  первая\nвторая  '),
        );
        final row = await _cardRow(card.id.getOrCrash());

        _expectUnit(result);
        expect(row.title, 'Заголовок');
        expect(row.description, 'первая\nвторая');
        expect(row.listId, list.id.getOrCrash());
        expect(row.position, card.position.getOrCrash());
        expect(row.createdAt, createdAt);
      });

      test('Scenario: Пустое описание — очистка через updateCard, '
          'list_id, position и created_at прежние', () async {
        final board = await _createBoard();
        final list = await _createList(boardId: board.id);
        currentTime = DateTime.utc(2026, 8, 2);
        final card = await _createCard(
          boardId: board.id,
          listId: list.id,
          description: 'До пятницы',
        );
        final createdAt = card.createdAt.millisecondsSinceEpoch;
        currentTime = DateTime.utc(2027, 2, 2);

        final result = await repository.updateCard(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: CardTitle('Позвонить'),
          description: CardDescription('   '),
        );
        final row = await _cardRow(card.id.getOrCrash());

        _expectUnit(result);
        expect(row.title, 'Позвонить');
        expect(row.description, '');
        expect(row.listId, list.id.getOrCrash());
        expect(row.position, card.position.getOrCrash());
        expect(row.createdAt, createdAt);
      });
    },
  );

  group('openspec/specs/kanban/cards.md — Requirement: Редактирование', () {
    test('Scenario: Успешное сохранение', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      currentTime = DateTime.utc(2026, 12, 5, 18, 46, 2);
      final card = await _createCard(boardId: board.id, listId: list.id);
      final other = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Рядом',
        description: 'рядом',
      );
      final createdAt = card.createdAt.millisecondsSinceEpoch;
      currentTime = DateTime.utc(2027, 3, 3);

      final result = await repository.updateCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: card.id,
        title: CardTitle('Позвонить клиенту'),
        description: CardDescription('До пятницы'),
      );
      final row = await _cardRow(card.id.getOrCrash());
      final otherRow = await _cardRow(other.id.getOrCrash());
      final detail = await _readDetail(board.id);

      _expectUnit(result);
      expect(row.title, 'Позвонить клиенту');
      expect(row.description, 'До пятницы');
      expect(row.listId, list.id.getOrCrash());
      expect(row.position, 1024);
      expect(row.createdAt, createdAt);
      expect(row.createdAt, isNot(currentTime.millisecondsSinceEpoch));
      expect(otherRow.title, 'Рядом');
      expect(otherRow.description, 'рядом');
      expect(otherRow.listId, list.id.getOrCrash());
      expect(otherRow.position, 2048);
      expect(otherRow.createdAt, other.createdAt.millisecondsSinceEpoch);
      expect(
        detail.lists.single.cards[0].title.getOrCrash(),
        'Позвонить клиенту',
      );
      expect(
        detail.lists.single.cards[0].description.getOrCrash(),
        'До пятницы',
      );
      expect(detail.lists.single.cards[0].position.getOrCrash(), 1024);
      expect(detail.lists.single.cards[1].title.getOrCrash(), 'Рядом');
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);
      const foreignCard = UniqueId.fromTrustedString(_cardA);

      await _expectUnchanged(
        () => repository.updateCard(
          ownerId: _owner,
          boardId: missing,
          cardId: graph.ownCard.id,
          title: CardTitle('Новое'),
          description: CardDescription('x'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.updateCard(
          ownerId: _owner,
          boardId: foreign,
          cardId: foreignCard,
          title: CardTitle('Новое'),
          description: CardDescription('x'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('отсутствующая карточка или карточка другой доски того же '
        'владельца -> cardNotFound, та карточка не изменена', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingCard);
      const foreignCard = UniqueId.fromTrustedString(_cardA);

      await _expectUnchanged(
        () => repository.updateCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: missing,
          title: CardTitle('Новое'),
          description: CardDescription('x'),
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'missing card',
      );
      await _expectUnchanged(
        () => repository.updateCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.secondCard.id,
          title: CardTitle('Новое'),
          description: CardDescription('x'),
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.updateCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: foreignCard,
          title: CardTitle('Новое'),
          description: CardDescription('x'),
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on a foreign board',
      );
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Удаление', () {
    test('Scenario: Подтверждение — позиции оставшихся карточек '
        'не пересчитываются', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final top = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Верх',
      );
      final middle = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Середина',
      );
      final bottom = await _createCard(
        boardId: board.id,
        listId: list.id,
        title: 'Низ',
      );

      expect(top.position.getOrCrash(), 1024);
      expect(middle.position.getOrCrash(), 2048);
      expect(bottom.position.getOrCrash(), 3072);

      final result = await repository.deleteCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: middle.id,
      );
      final rows = await _cardsIn(list.id.getOrCrash());

      _expectUnit(result);
      expect(await _count('boards'), 1);
      expect(await _count('board_lists'), 1);
      expect(await _count('cards'), 2);
      expect(
        await _rawIds('cards'),
        unorderedEquals([top.id.getOrCrash(), bottom.id.getOrCrash()]),
      );
      expect(
        [for (final row in rows) (row.id, row.position, row.title)],
        [
          (top.id.getOrCrash(), 1024.0, 'Верх'),
          (bottom.id.getOrCrash(), 3072.0, 'Низ'),
        ],
      );
    });

    test('отсутствующая или чужая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);
      const foreignCard = UniqueId.fromTrustedString(_cardA);

      await _expectUnchanged(
        () => repository.deleteCard(
          ownerId: _owner,
          boardId: missing,
          cardId: graph.ownCard.id,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.deleteCard(
          ownerId: _owner,
          boardId: foreign,
          cardId: foreignCard,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('отсутствующая карточка или карточка другой доски того же '
        'владельца -> cardNotFound, та карточка цела', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingCard);
      const foreignCard = UniqueId.fromTrustedString(_cardA);

      await _expectUnchanged(
        () => repository.deleteCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: missing,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'missing card',
      );
      await _expectUnchanged(
        () => repository.deleteCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.secondCard.id,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.deleteCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: foreignCard,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on a foreign board',
      );
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Тексты ошибок', () {
    test('updateCard — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final card = await _createCard(boardId: board.id, listId: list.id);
      await _closeDatabase();

      final result = await repository.updateCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: card.id,
        title: CardTitle('Позвонить клиенту'),
        description: CardDescription('До пятницы'),
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });

    test('deleteCard — databaseFailure при закрытой базе', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final card = await _createCard(boardId: board.id, listId: list.id);
      await _closeDatabase();

      final result = await repository.deleteCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: card.id,
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Перестановка', () {
    test('Scenario: Перенос в начало — watchBoard показывает '
        'третью, первую, вторую', () async {
      final board = await _boardWithColumns([
        (_listA, 'Первая', 1024),
        (_listB, 'Вторая', 2048),
        (_listC, 'Третья', 3072),
      ]);
      await _insertCard(
        id: _cardA,
        listId: _listC,
        title: 'В третьей',
        description: 'stay',
        position: 1024,
        createdAt: 9,
      );

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listCId,
        targetIndex: 0,
      );
      final detail = await _readDetail(board.id);

      _expectUnit(result);
      expect(
        detail.lists.map((column) => column.list.id.getOrCrash()).toList(),
        [_listC, _listA, _listB],
      );
      expect(detail.lists.map((column) => column.list.position.getOrCrash()), [
        512,
        1024,
        2048,
      ]);
      expect(detail.lists.map((column) => column.list.title.getOrCrash()), [
        'Третья',
        'Первая',
        'Вторая',
      ]);
      expect(detail.lists.first.cards.single.id.getOrCrash(), _cardA);
      expect(detail.lists.first.cards.single.position.getOrCrash(), 1024);
      expect(detail.lists.first.cards.single.description.getOrCrash(), 'stay');
      await _expectListPositions(board.id.getOrCrash(), [
        (_listC, 512),
        (_listA, 1024),
        (_listB, 2048),
      ]);
    });

    test('ordering.md Scenario: Вставка между соседями — '
        'первая на targetIndex 1 получает 2560.0', () async {
      final board = await _boardWithColumns([
        (_listA, 'Первая', 1024),
        (_listB, 'Вторая', 2048),
        (_listC, 'Третья', 3072),
      ]);

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listAId,
        targetIndex: 1,
      );

      _expectUnit(result);
      await _expectListPositions(board.id.getOrCrash(), [
        (_listB, 2048),
        (_listA, 2560),
        (_listC, 3072),
      ]);
    });

    test('ordering.md Scenario: Вставка в конец — '
        'позиция равна last + 1024.0', () async {
      final board = await _boardWithColumns([
        (_listA, 'Первая', 1024),
        (_listB, 'Вторая', 2048),
        (_listC, 'Третья', 3072),
      ]);

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listAId,
        targetIndex: 2,
      );

      _expectUnit(result);
      await _expectListPositions(board.id.getOrCrash(), [
        (_listB, 2048),
        (_listC, 3072),
        (_listA, 4096),
      ]);
    });

    test('Scenario: Отмена жеста или перенос на прежнее место — '
        'малый зазор не пишет и не перенумеровывает', () async {
      final prepend = await _boardWithColumns([
        (_listA, 'Первая', 0.001),
        (_listB, 'Вторая', 0.0015),
      ]);
      final between = await _createBoard(title: 'Между');
      final betweenId = between.id.getOrCrash();
      await _insertList(
        id: _listC,
        boardId: betweenId,
        title: 'Левая',
        position: 100,
      );
      await _insertList(
        id: _listD,
        boardId: betweenId,
        title: 'Середина',
        position: 100.0005,
      );
      await _insertList(
        id: _listE,
        boardId: betweenId,
        title: 'Правая',
        position: 100.001,
      );
      await _abortAnyUpdate('board_lists');

      final single = await repository.reorderLists(
        ownerId: _owner,
        boardId: prepend.id,
        listId: _listAId,
        targetIndex: 0,
      );
      final middle = await repository.reorderLists(
        ownerId: _owner,
        boardId: between.id,
        listId: _listDId,
        targetIndex: 1,
      );

      _expectUnit(single);
      _expectUnit(middle);
      await _expectListPositions(prepend.id.getOrCrash(), [
        (_listA, 0.001),
        (_listB, 0.0015),
      ]);
      await _expectListPositions(betweenId, [
        (_listC, 100),
        (_listD, 100.0005),
        (_listE, 100.001),
      ]);
    });

    test('ordering.md Scenario: Зазор слишком мал — '
        'вставка между 100.0 и 100.001, переносимая получает 1536.0', () async {
      final board = await _boardWithColumns([
        (_listC, 'Перенос', 500),
        (_listA, 'Левая', 100),
        (_listB, 'Правая', 100.001),
      ]);
      final other = await _createBoard(title: 'Другая');
      await _insertList(
        id: _listD,
        boardId: other.id.getOrCrash(),
        title: 'Там',
        position: 100,
      );

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listCId,
        targetIndex: 1,
      );

      _expectUnit(result);
      await _expectListPositions(board.id.getOrCrash(), [
        (_listA, 1024),
        (_listC, 1536),
        (_listB, 2048),
      ]);
      await _expectListPositions(other.id.getOrCrash(), [(_listD, 100)]);
    });

    test('ordering.md Scenario: Зазор слишком мал — '
        'тай-брейк position ASC, id ASC при одинаковых позициях', () async {
      final board = await _createBoard();
      final boardId = board.id.getOrCrash();
      await _insertList(
        id: _listB,
        boardId: boardId,
        title: 'B',
        position: 100,
      );
      await _insertList(
        id: _listA,
        boardId: boardId,
        title: 'A',
        position: 100,
      );
      await _insertList(
        id: _listC,
        boardId: boardId,
        title: 'C',
        position: 500,
      );

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listCId,
        targetIndex: 1,
      );

      _expectUnit(result);
      await _expectListPositions(boardId, [
        (_listA, 1024),
        (_listC, 1536),
        (_listB, 2048),
      ]);
    });

    test('ordering.md Scenario: Зазор слишком мал — '
        'вставка в начало при first < 0.002 даёт 512.0', () async {
      final board = await _boardWithColumns([
        (_listA, 'Первая', 0.0015),
        (_listB, 'Вторая', 50),
        (_listC, 'Третья', 80),
      ]);

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listCId,
        targetIndex: 0,
      );

      _expectUnit(result);
      await _expectListPositions(board.id.getOrCrash(), [
        (_listC, 512),
        (_listA, 1024),
        (_listB, 2048),
      ]);
    });

    test('Scenario: Отказ записи — BEFORE UPDATE trigger откатывает '
        'перенумерацию и перенос', () async {
      final board = await _boardWithColumns([
        (_listC, 'Перенос', 500),
        (_listA, 'Левая', 100),
        (_listB, 'Правая', 100.001),
      ]);
      await _abortOnSecondUpdate('board_lists');

      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: board.id,
          listId: _listCId,
          targetIndex: 1,
        ),
        const KanbanFailure.databaseFailure(),
        reason: 'list reorder rollback',
      );
    });

    test('чужая или отсутствующая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);

      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: missing,
          listId: graph.ownList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: foreign,
          listId: _listAId,
          targetIndex: 0,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('Scenario: Колонка другой доски — отсутствующая или чужая колонка '
        '-> listNotFound, база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingList);

      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: missing,
          targetIndex: 0,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'missing list',
      );
      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: graph.secondList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.reorderLists(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          listId: _listAId,
          targetIndex: 0,
        ),
        const KanbanFailure.listNotFound(),
        reason: 'list on a foreign board',
      );
    });

    test(
      'некорректный targetIndex -> databaseFailure, база не меняется',
      () async {
        final board = await _boardWithColumns([
          (_listA, 'A', 1024),
          (_listB, 'B', 2048),
          (_listC, 'C', 3072),
        ]);
        final single = await _createBoard(title: 'Одна');
        await _insertList(
          id: _listD,
          boardId: single.id.getOrCrash(),
          title: 'Единственная',
          position: 1024,
        );

        await _expectUnchanged(
          () => repository.reorderLists(
            ownerId: _owner,
            boardId: board.id,
            listId: _listAId,
            targetIndex: -1,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'targetIndex < 0',
        );
        await _expectUnchanged(
          () => repository.reorderLists(
            ownerId: _owner,
            boardId: board.id,
            listId: _listAId,
            targetIndex: 3,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'targetIndex > neighbors.length',
        );
        await _expectUnchanged(
          () => repository.reorderLists(
            ownerId: _owner,
            boardId: single.id,
            listId: _listDId,
            targetIndex: 1,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'only column, targetIndex 1',
        );
      },
    );

    test('databaseFailure при закрытой базе', () async {
      final board = await _boardWithColumns([(_listA, 'A', 1024)]);
      await _closeDatabase();

      final result = await repository.reorderLists(
        ownerId: _owner,
        boardId: board.id,
        listId: _listAId,
        targetIndex: 0,
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Перетаскивание', () {
    test('Scenario: Ниже внутри той же колонки — '
        'A на targetIndex 1 получает 2560.0', () async {
      final board = await _boardWithColumns([(_listA, 'Колонка', 1024)]);
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'A',
        description: '',
        position: 1024,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardB,
        listId: _listA,
        title: 'B',
        description: '',
        position: 2048,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardC,
        listId: _listA,
        title: 'C',
        description: '',
        position: 3072,
        createdAt: 3,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listAId,
        targetIndex: 1,
      );
      final cards = (await _readDetail(board.id)).lists.single.cards;

      _expectUnit(result);
      expect(cards.map((card) => card.id.getOrCrash()).toList(), [
        _cardB,
        _cardA,
        _cardC,
      ]);
      expect(cards.map((card) => card.position.getOrCrash()).toList(), [
        2048,
        2560,
        3072,
      ]);
    });

    test('вставка в начало той же колонки — позиция 512.0', () async {
      final board = await _columnWithCards([
        (_cardA, 'A', '', 1024, 1),
        (_cardB, 'B', '', 2048, 2),
        (_cardC, 'C', '', 3072, 3),
      ]);

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardCId,
        targetListId: _listAId,
        targetIndex: 0,
      );

      _expectUnit(result);
      await _expectCardPositions(_listA, [
        (_cardC, 512),
        (_cardA, 1024),
        (_cardB, 2048),
      ]);
    });

    test('вставка в конец той же колонки — позиция last + 1024.0', () async {
      final board = await _columnWithCards([
        (_cardA, 'A', '', 1024, 1),
        (_cardB, 'B', '', 2048, 2),
        (_cardC, 'C', '', 3072, 3),
      ]);

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listAId,
        targetIndex: 2,
      );

      _expectUnit(result);
      await _expectCardPositions(_listA, [
        (_cardB, 2048),
        (_cardC, 3072),
        (_cardA, 4096),
      ]);
    });

    test('Scenario: В другую колонку — позиция 1536.0, '
        'исходная колонка и текст карточки целы', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'Позвонить',
        description: 'До пятницы\nутро',
        position: 1024,
        createdAt: 424242,
      );
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: 'здесь',
        position: 2048,
        createdAt: 7,
      );
      await _insertCard(
        id: _cardB,
        listId: _listB,
        title: 'B',
        description: '',
        position: 1024,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardC,
        listId: _listB,
        title: 'C',
        description: '',
        position: 2048,
        createdAt: 3,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listBId,
        targetIndex: 1,
      );
      final moved = await _cardRow(_cardA);
      final detail = await _readDetail(board.id);

      _expectUnit(result);
      expect(moved.listId, _listB);
      expect(moved.position, 1536);
      expect(moved.title, 'Позвонить');
      expect(moved.description, 'До пятницы\nутро');
      expect(moved.createdAt, 424242);
      await _expectCardPositions(_listA, [(_cardD, 2048)]);
      await _expectCardPositions(_listB, [
        (_cardB, 1024),
        (_cardA, 1536),
        (_cardC, 2048),
      ]);
      expect((await _listRow(_listA)).position, 1024);
      expect((await _listRow(_listB)).position, 2048);
      final source = detail.lists.singleWhere(
        (column) => column.list.id.getOrCrash() == _listA,
      );
      expect(source.cards.single.title.getOrCrash(), 'Остаться');
      expect(source.cards.single.position.getOrCrash(), 2048);
    });

    test('Scenario: В начало другой колонки — позиция 512.0', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: '',
        position: 3333,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'A',
        description: 'keep',
        position: 2048,
        createdAt: 8,
      );
      await _insertCard(
        id: _cardB,
        listId: _listB,
        title: 'B',
        description: '',
        position: 1024,
        createdAt: 2,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listBId,
        targetIndex: 0,
      );
      final moved = await _cardRow(_cardA);

      _expectUnit(result);
      expect(moved.listId, _listB);
      expect(moved.position, 512);
      expect(moved.description, 'keep');
      expect(moved.createdAt, 8);
      await _expectCardPositions(_listA, [(_cardD, 3333)]);
      await _expectCardPositions(_listB, [(_cardA, 512), (_cardB, 1024)]);
    });

    test('Scenario: Перенос в пустую колонку — '
        'ordering.md Scenario: Пустой контейнер, позиция 1024.0', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'Позвонить',
        description: 'текст',
        position: 1024,
        createdAt: 11,
      );
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: '',
        position: 2048,
        createdAt: 12,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listBId,
        targetIndex: 0,
      );
      final moved = await _cardRow(_cardA);

      _expectUnit(result);
      expect(moved.listId, _listB);
      expect(moved.position, 1024);
      expect(moved.title, 'Позвонить');
      expect(moved.description, 'текст');
      expect(moved.createdAt, 11);
      await _expectCardPositions(_listA, [(_cardD, 2048)]);
      await _expectCardPositions(_listB, [(_cardA, 1024)]);
    });

    test('Scenario: Перенос на прежнее место — '
        'малый зазор не пишет и не перенумеровывает', () async {
      final board = await _columnWithCards([
        (_cardA, 'A', '', 0.001, 1),
        (_cardB, 'B', 'keep', 0.0015, 2),
      ]);
      final between = await _createBoard(title: 'Между');
      final middleList = await _createList(boardId: between.id, title: 'Ряд');
      await _insertCard(
        id: _cardC,
        listId: middleList.id.getOrCrash(),
        title: 'C',
        description: '',
        position: 100,
        createdAt: 3,
      );
      await _insertCard(
        id: _cardD,
        listId: middleList.id.getOrCrash(),
        title: 'D',
        description: '',
        position: 100.0005,
        createdAt: 4,
      );
      await _insertCard(
        id: _cardE,
        listId: middleList.id.getOrCrash(),
        title: 'E',
        description: '',
        position: 100.001,
        createdAt: 5,
      );
      await _abortAnyUpdate('cards');

      final atStart = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listAId,
        targetIndex: 0,
      );
      final atMiddle = await repository.moveCard(
        ownerId: _owner,
        boardId: between.id,
        cardId: _cardDId,
        targetListId: middleList.id,
        targetIndex: 1,
      );

      _expectUnit(atStart);
      _expectUnit(atMiddle);
      await _expectCardPositions(_listA, [(_cardA, 0.001), (_cardB, 0.0015)]);
      expect((await _cardRow(_cardB)).description, 'keep');
      await _expectCardPositions(middleList.id.getOrCrash(), [
        (_cardC, 100),
        (_cardD, 100.0005),
        (_cardE, 100.001),
      ]);
    });

    test(
      'ordering.md Scenario: Зазор слишком мал — '
      'внутри колонки между 100.0 и 100.001 переносимая получает 1536.0',
      () async {
        final board = await _twoColumns();
        await _insertCard(
          id: _cardC,
          listId: _listA,
          title: 'C',
          description: '',
          position: 50,
          createdAt: 3,
        );
        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'A',
          description: '',
          position: 100,
          createdAt: 1,
        );
        await _insertCard(
          id: _cardB,
          listId: _listA,
          title: 'B',
          description: '',
          position: 100.001,
          createdAt: 2,
        );
        await _insertCard(
          id: _cardD,
          listId: _listB,
          title: 'Чужая колонка',
          description: 'stay',
          position: 50,
          createdAt: 4,
        );

        final result = await repository.moveCard(
          ownerId: _owner,
          boardId: board.id,
          cardId: _cardCId,
          targetListId: _listAId,
          targetIndex: 1,
        );

        _expectUnit(result);
        await _expectCardPositions(_listA, [
          (_cardA, 1024),
          (_cardC, 1536),
          (_cardB, 2048),
        ]);
        await _expectCardPositions(_listB, [(_cardD, 50)]);
      },
    );

    test(
      'ordering.md Scenario: Зазор слишком мал — '
      'вставка в начало той же колонки при first < 0.002 даёт 512.0',
      () async {
        final board = await _columnWithCards([
          (_cardA, 'A', '', 0.0015, 1),
          (_cardB, 'B', '', 50, 2),
          (_cardC, 'C', '', 80, 3),
        ]);

        final result = await repository.moveCard(
          ownerId: _owner,
          boardId: board.id,
          cardId: _cardCId,
          targetListId: _listAId,
          targetIndex: 0,
        );

        _expectUnit(result);
        await _expectCardPositions(_listA, [
          (_cardC, 512),
          (_cardA, 1024),
          (_cardB, 2048),
        ]);
      },
    );

    test('ordering.md Scenario: Зазор слишком мал — '
        'тай-брейк карточек position ASC, id ASC', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final listId = list.id.getOrCrash();
      await _insertCard(
        id: _cardB,
        listId: listId,
        title: 'B',
        description: '',
        position: 100,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardA,
        listId: listId,
        title: 'A',
        description: '',
        position: 100,
        createdAt: 1,
      );
      await _insertCard(
        id: _cardC,
        listId: listId,
        title: 'C',
        description: '',
        position: 500,
        createdAt: 3,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardCId,
        targetListId: list.id,
        targetIndex: 1,
      );

      _expectUnit(result);
      await _expectCardPositions(listId, [
        (_cardA, 1024),
        (_cardC, 1536),
        (_cardB, 2048),
      ]);
    });

    test('ordering.md Scenario: Зазор слишком мал — '
        'перенос из другой колонки не перенумеровывает исходную', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: 'исходная',
        position: 50,
        createdAt: 4,
      );
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'Позвонить',
        description: 'До пятницы\nутро',
        position: 77,
        createdAt: 424242,
      );
      await _insertCard(
        id: _cardB,
        listId: _listB,
        title: 'B',
        description: '',
        position: 100,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardC,
        listId: _listB,
        title: 'C',
        description: '',
        position: 100.001,
        createdAt: 3,
      );

      final between = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listBId,
        targetIndex: 1,
      );
      final moved = await _cardRow(_cardA);

      _expectUnit(between);
      expect(moved.listId, _listB);
      expect(moved.position, 1536);
      expect(moved.title, 'Позвонить');
      expect(moved.description, 'До пятницы\nутро');
      expect(moved.createdAt, 424242);
      await _expectCardPositions(_listA, [(_cardD, 50)]);
      await _expectCardPositions(_listB, [
        (_cardB, 1024),
        (_cardA, 1536),
        (_cardC, 2048),
      ]);
    });

    test('ordering.md Scenario: Зазор слишком мал — '
        'в начало другой колонки при first < 0.002, исходная цела', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: '',
        position: 50,
        createdAt: 4,
      );
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'A',
        description: 'keep',
        position: 77,
        createdAt: 9,
      );
      await _insertCard(
        id: _cardB,
        listId: _listB,
        title: 'B',
        description: '',
        position: 0.0015,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardC,
        listId: _listB,
        title: 'C',
        description: '',
        position: 50,
        createdAt: 3,
      );

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listBId,
        targetIndex: 0,
      );
      final moved = await _cardRow(_cardA);

      _expectUnit(result);
      expect(moved.listId, _listB);
      expect(moved.position, 512);
      expect(moved.description, 'keep');
      expect(moved.createdAt, 9);
      await _expectCardPositions(_listA, [(_cardD, 50)]);
      await _expectCardPositions(_listB, [
        (_cardA, 512),
        (_cardB, 1024),
        (_cardC, 2048),
      ]);
    });

    test('Scenario: Сбой транзакции — BEFORE UPDATE trigger откатывает '
        'перенумерацию и перенос', () async {
      final board = await _twoColumns();
      await _insertCard(
        id: _cardD,
        listId: _listA,
        title: 'Остаться',
        description: 'исходная',
        position: 50,
        createdAt: 4,
      );
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'A',
        description: 'keep',
        position: 77,
        createdAt: 424242,
      );
      await _insertCard(
        id: _cardB,
        listId: _listB,
        title: 'B',
        description: '',
        position: 100,
        createdAt: 2,
      );
      await _insertCard(
        id: _cardC,
        listId: _listB,
        title: 'C',
        description: '',
        position: 100.001,
        createdAt: 3,
      );
      await _abortOnSecondUpdate('cards');

      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: board.id,
          cardId: _cardAId,
          targetListId: _listBId,
          targetIndex: 1,
        ),
        const KanbanFailure.databaseFailure(),
        reason: 'card move rollback',
      );
    });

    test(
      'Scenario: Колонка другой доски — listNotFound, база не меняется',
      () async {
        final graph = await _seedGraph();
        const missing = UniqueId.fromTrustedString(_missingList);
        const missingCard = UniqueId.fromTrustedString(_missingCard);

        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetListId: missing,
            targetIndex: 0,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'missing target list',
        );
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetListId: graph.secondList.id,
            targetIndex: 0,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'target list on another board of the same user',
        );
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetListId: _listAId,
            targetIndex: 0,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'target list on a foreign board',
        );
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: missingCard,
            targetListId: missing,
            targetIndex: 0,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'missing target list is reported before the card',
        );
      },
    );

    test('чужая или отсутствующая доска -> boardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingBoard);
      const foreign = UniqueId.fromTrustedString(_boardForeign);

      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: missing,
          cardId: graph.ownCard.id,
          targetListId: graph.ownList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: foreign,
          cardId: _cardAId,
          targetListId: _listAId,
          targetIndex: 0,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
    });

    test('отсутствующая или чужая карточка -> cardNotFound, '
        'база не меняется', () async {
      final graph = await _seedGraph();
      const missing = UniqueId.fromTrustedString(_missingCard);

      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: missing,
          targetListId: graph.ownList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'missing card',
      );
      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.secondCard.id,
          targetListId: graph.ownList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on another board of the same user',
      );
      await _expectUnchanged(
        () => repository.moveCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: _cardAId,
          targetListId: graph.ownList.id,
          targetIndex: 0,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'card on a foreign board',
      );
    });

    test(
      'некорректный targetIndex -> databaseFailure, база не меняется',
      () async {
        final board = await _twoColumns();
        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'A',
          description: '',
          position: 1024,
          createdAt: 1,
        );
        await _insertCard(
          id: _cardB,
          listId: _listA,
          title: 'B',
          description: '',
          position: 2048,
          createdAt: 2,
        );
        await _insertCard(
          id: _cardC,
          listId: _listA,
          title: 'C',
          description: '',
          position: 3072,
          createdAt: 3,
        );
        await _insertCard(
          id: _cardD,
          listId: _listB,
          title: 'D',
          description: '',
          position: 1024,
          createdAt: 4,
        );

        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: board.id,
            cardId: _cardAId,
            targetListId: _listAId,
            targetIndex: -1,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'targetIndex < 0',
        );
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: board.id,
            cardId: _cardAId,
            targetListId: _listAId,
            targetIndex: 3,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'targetIndex > neighbors.length in the same column',
        );
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: board.id,
            cardId: _cardAId,
            targetListId: _listBId,
            targetIndex: 2,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'targetIndex > neighbors.length in the other column',
        );
        final empty = await _createList(boardId: board.id, title: 'Пусто');
        await _expectUnchanged(
          () => repository.moveCard(
            ownerId: _owner,
            boardId: board.id,
            cardId: _cardAId,
            targetListId: empty.id,
            targetIndex: 1,
          ),
          const KanbanFailure.databaseFailure(),
          reason: 'empty column, targetIndex 1',
        );
      },
    );

    test('databaseFailure при закрытой базе', () async {
      final board = await _columnWithCards([(_cardA, 'A', '', 1024, 1)]);
      await _closeDatabase();

      final result = await repository.moveCard(
        ownerId: _owner,
        boardId: board.id,
        cardId: _cardAId,
        targetListId: _listAId,
        targetIndex: 0,
      );

      _expectLeft(result, const KanbanFailure.databaseFailure());
    });
  });

  group('openspec/specs/kanban — смена цвета досок, колонок и карточек', () {
    test(
      'boards.md Requirement: Изменение цвета — обновляет только color_hex, '
      'watchBoards и watchBoard эмитят новый цвет, владение проверяется',
      () async {
        final graph = await _seedGraph();
        final boardEvents = _Events(repository.watchBoards(_owner));
        addTearDown(boardEvents.close);
        final detailEvents = _Events(
          repository.watchBoard(ownerId: _owner, boardId: graph.ownBoard.id),
        );
        addTearDown(detailEvents.close);
        await boardEvents.next();
        await detailEvents.next();

        _expectUnit(
          await repository.updateBoardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            color: BoardColor('#89609E'),
          ),
        );

        final boardsAfter = _requireRight(await boardEvents.next());
        final updatedBoard = boardsAfter.singleWhere(
          (board) => board.id == graph.ownBoard.id,
        );
        expect(updatedBoard.color.getOrCrash(), '#89609E');
        expect(updatedBoard.title, graph.ownBoard.title);
        expect(updatedBoard.createdAt, graph.ownBoard.createdAt);

        final detailAfter = _requireRight(await detailEvents.next());
        expect(detailAfter.board.color.getOrCrash(), '#89609E');

        await _expectUnchanged(
          () => repository.updateBoardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_boardForeign),
            color: BoardColor('#B04632'),
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign board color update must fail with boardNotFound',
        );
        await _expectUnchanged(
          () => repository.updateBoardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_missingBoard),
            color: BoardColor('#B04632'),
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'missing board color update must fail with boardNotFound',
        );

        await _closeDatabase();
        _expectLeft(
          await repository.updateBoardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            color: BoardColor('#00AECC'),
          ),
          const KanbanFailure.databaseFailure(),
        );
      },
    );

    test(
      'lists.md Requirement: Меню и цвет колонки — назначение, сброс в null, '
      'сохранение при переименовании/перестановке и проверка владения',
      () async {
        final graph = await _seedGraph();
        final secondOnOwn = await _createList(
          boardId: graph.ownBoard.id,
          title: 'Вторая на своей',
        );
        final detailEvents = _Events(
          repository.watchBoard(ownerId: _owner, boardId: graph.ownBoard.id),
        );
        addTearDown(detailEvents.close);
        final initial = _requireRight(await detailEvents.next());
        expect(initial.lists.first.list.color, isNull);

        _expectUnit(
          await repository.updateListColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.ownList.id,
            color: BoardColor('#D29034'),
          ),
        );

        final colored = _requireRight(await detailEvents.next());
        final coloredList = colored.lists.first.list;
        expect(coloredList.color?.getOrCrash(), '#D29034');
        expect(coloredList.title, graph.ownList.title);
        expect(coloredList.position, graph.ownList.position);

        // renameList and reorderLists must keep the assigned color.
        _expectUnit(
          await repository.renameList(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.ownList.id,
            title: ListTitle('Новое имя'),
          ),
        );
        final renamed = _requireRight(await detailEvents.next());
        expect(renamed.lists.first.list.color?.getOrCrash(), '#D29034');

        _expectUnit(
          await repository.reorderLists(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.ownList.id,
            targetIndex: 1,
          ),
        );
        final reordered = _requireRight(await detailEvents.next());
        expect(reordered.lists.last.list.id, graph.ownList.id);
        expect(reordered.lists.last.list.color?.getOrCrash(), '#D29034');
        expect(reordered.lists.first.list.id, secondOnOwn.id);

        // Reset color to null.
        _expectUnit(
          await repository.updateListColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.ownList.id,
            color: null,
          ),
        );
        final reset = _requireRight(await detailEvents.next());
        expect(reset.lists.last.list.color, isNull);

        await _expectUnchanged(
          () => repository.updateListColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_boardForeign),
            listId: graph.ownList.id,
            color: BoardColor('#519839'),
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign board must return boardNotFound',
        );
        await _expectUnchanged(
          () => repository.updateListColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.secondList.id,
            color: BoardColor('#519839'),
          ),
          const KanbanFailure.listNotFound(),
          reason: 'list from another board must return listNotFound',
        );
        await _expectUnchanged(
          () => repository.updateListColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: const UniqueId.fromTrustedString(_missingList),
            color: BoardColor('#519839'),
          ),
          const KanbanFailure.listNotFound(),
          reason: 'missing list must return listNotFound',
        );

        await _closeDatabase();
        _expectLeft(
          await repository.updateListColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            listId: graph.ownList.id,
            color: BoardColor('#519839'),
          ),
          const KanbanFailure.databaseFailure(),
        );
      },
    );

    test(
      'cards.md Requirement: Меню и цвет карточки — назначение, сброс в null, '
      'сохранение при updateCard/moveCard и проверка владения',
      () async {
        final graph = await _seedGraph();
        final secondList = await _createList(
          boardId: graph.ownBoard.id,
          title: 'В работе',
        );
        final detailEvents = _Events(
          repository.watchBoard(ownerId: _owner, boardId: graph.ownBoard.id),
        );
        addTearDown(detailEvents.close);
        final initial = _requireRight(await detailEvents.next());
        expect(initial.lists.first.cards.single.color, isNull);

        _expectUnit(
          await repository.updateCardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            color: BoardColor('#B04632'),
          ),
        );

        final colored = _requireRight(await detailEvents.next());
        final coloredCard = colored.lists.first.cards.single;
        expect(coloredCard.color?.getOrCrash(), '#B04632');
        expect(coloredCard.title, graph.ownCard.title);
        expect(coloredCard.description, graph.ownCard.description);
        expect(coloredCard.position, graph.ownCard.position);
        expect(coloredCard.createdAt, graph.ownCard.createdAt);

        // updateCard and moveCard must preserve assigned color.
        _expectUnit(
          await repository.updateCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            title: CardTitle('Обновлённая'),
            description: CardDescription('Новое описание'),
          ),
        );
        final updated = _requireRight(await detailEvents.next());
        expect(updated.lists.first.cards.single.color?.getOrCrash(), '#B04632');

        _expectUnit(
          await repository.moveCard(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetListId: secondList.id,
            targetIndex: 0,
          ),
        );
        final moved = _requireRight(await detailEvents.next());
        expect(moved.lists.last.cards.single.color?.getOrCrash(), '#B04632');

        // Reset color to null.
        _expectUnit(
          await repository.updateCardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            color: null,
          ),
        );
        final reset = _requireRight(await detailEvents.next());
        expect(reset.lists.last.cards.single.color, isNull);

        await _expectUnchanged(
          () => repository.updateCardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_boardForeign),
            cardId: graph.ownCard.id,
            color: BoardColor('#00AECC'),
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign board must return boardNotFound',
        );
        await _expectUnchanged(
          () => repository.updateCardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.secondCard.id,
            color: BoardColor('#00AECC'),
          ),
          const KanbanFailure.cardNotFound(),
          reason: 'card from another board must return cardNotFound',
        );
        await _expectUnchanged(
          () => repository.updateCardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: const UniqueId.fromTrustedString(_missingCard),
            color: BoardColor('#00AECC'),
          ),
          const KanbanFailure.cardNotFound(),
          reason: 'missing card must return cardNotFound',
        );

        await _closeDatabase();
        _expectLeft(
          await repository.updateCardColor(
            ownerId: _owner,
            boardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            color: BoardColor('#00AECC'),
          ),
          const KanbanFailure.databaseFailure(),
        );
      },
    );
  });

  group(
    'openspec/specs/kanban/boards.md — Requirement: Перестановка досок',
    () {
      test(
        'Scenario: Перенос доски в начало, середину и конец сетки',
        () async {
          await _insertBoard(
            id: _board1,
            ownerId: _ownerId,
            title: 'A',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: 100,
          );
          await _insertBoard(
            id: _board2,
            ownerId: _ownerId,
            title: 'B',
            colorHex: '#519839',
            position: 2048,
            createdAt: 200,
          );
          await _insertBoard(
            id: _board3,
            ownerId: _ownerId,
            title: 'C',
            colorHex: '#D29034',
            position: 3072,
            createdAt: 300,
          );

          // C -> начало (targetIndex = 0) => 512.0
          _expectUnit(
            await repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board3),
              targetIndex: 0,
            ),
          );
          var boards = await _readBoards();
          expect(_boardIds(boards), [_board3, _board1, _board2]);
          expect(
            [for (final b in boards) b.position.getOrCrash()],
            [512.0, 1024.0, 2048.0],
          );

          // C -> середина (между A и B, targetIndex = 1) => 1536.0
          _expectUnit(
            await repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board3),
              targetIndex: 1,
            ),
          );
          boards = await _readBoards();
          expect(_boardIds(boards), [_board1, _board3, _board2]);
          expect(
            [for (final b in boards) b.position.getOrCrash()],
            [1024.0, 1536.0, 2048.0],
          );

          // A -> конец (targetIndex = 2) => 3072.0
          _expectUnit(
            await repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board1),
              targetIndex: 2,
            ),
          );
          boards = await _readBoards();
          expect(_boardIds(boards), [_board3, _board2, _board1]);
          expect(
            [for (final b in boards) b.position.getOrCrash()],
            [1536.0, 2048.0, 3072.0],
          );
        },
      );

      test(
        'Scenario: Отмена жеста или перенос на прежнее место — no-op',
        () async {
          await _insertBoard(
            id: _board1,
            ownerId: _ownerId,
            title: 'A',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: 100,
          );
          await _insertBoard(
            id: _board2,
            ownerId: _ownerId,
            title: 'B',
            colorHex: '#519839',
            position: 1024.0005,
            createdAt: 200,
          );
          await _abortAnyUpdate('boards');
          final before = await _dump();

          _expectUnit(
            await repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board1),
              targetIndex: 0,
            ),
          );
          expect(await _dump(), before);
        },
      );

      test(
        'Scenario: Зазор слишком мал — перенумерация и откат при сбое',
        () async {
          await _insertBoard(
            id: _board1,
            ownerId: _ownerId,
            title: 'A',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: 100,
          );
          await _insertBoard(
            id: _board2,
            ownerId: _ownerId,
            title: 'B',
            colorHex: '#519839',
            position: 1024.001,
            createdAt: 200,
          );
          await _insertBoard(
            id: _board3,
            ownerId: _ownerId,
            title: 'C',
            colorHex: '#D29034',
            position: 2048,
            createdAt: 300,
          );

          // Сбой на втором UPDATE откатывает всю транзакцию.
          await _abortOnSecondUpdate('boards');
          await _expectUnchanged(
            () => repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board3),
              targetIndex: 1,
            ),
            const KanbanFailure.databaseFailure(),
            reason: 'reorderBoards rollback',
          );
          await database.customStatement('DROP TRIGGER abort_second_update');
          await database.customStatement('DROP TABLE update_tally');

          // После снятия сбоя перенумерация проходит штатно.
          _expectUnit(
            await repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_board3),
              targetIndex: 1,
            ),
          );
          final boards = await _readBoards();
          expect(_boardIds(boards), [_board1, _board3, _board2]);
          expect(
            [for (final b in boards) b.position.getOrCrash()],
            [1024.0, 1536.0, 2048.0],
          );
        },
      );

      test(
        'Scenario: Перестановка чужой или отсутствующей доски -> boardNotFound',
        () async {
          await _insertUser(_otherOwnerId);
          await _insertBoard(
            id: _board1,
            ownerId: _ownerId,
            title: 'Своя',
            colorHex: '#0079BF',
            position: 1024,
            createdAt: 100,
          );
          await _insertBoard(
            id: _boardForeign,
            ownerId: _otherOwnerId,
            title: 'Чужая',
            colorHex: '#D29034',
            position: 1024,
            createdAt: 100,
          );

          await _expectUnchanged(
            () => repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_boardForeign),
              targetIndex: 0,
            ),
            const KanbanFailure.boardNotFound(),
            reason: 'foreign board reorder',
          );
          await _expectUnchanged(
            () => repository.reorderBoards(
              ownerId: _owner,
              boardId: const UniqueId.fromTrustedString(_missingBoard),
              targetIndex: 0,
            ),
            const KanbanFailure.boardNotFound(),
            reason: 'missing board reorder',
          );
        },
      );

      test('renameBoard, updateBoardColor сохраняют position; deleteBoard не '
          'пересчитывает позиции остальных досок', () async {
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Первая',
          colorHex: '#0079BF',
          position: 512,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Вторая',
          colorHex: '#519839',
          position: 1536,
          createdAt: 200,
        );

        _expectUnit(
          await repository.renameBoard(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_board2),
            title: BoardTitle('Обновлённая'),
          ),
        );
        _expectUnit(
          await repository.updateBoardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_board2),
            color: BoardColor('#89609E'),
          ),
        );
        expect((await _boardRow(_board2)).position, 1536);

        _expectUnit(
          await repository.deleteBoard(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_board1),
          ),
        );
        expect((await _boardRow(_board2)).position, 1536);
      });
    },
  );

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Перенос карточки между досками', () {
    test('listBoardsWithLists возвращает доски и колонки владельца в '
        'порядке position ASC, id ASC, скрывая чужие', () async {
      await _insertUser(_otherOwnerId);
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#B04632',
        position: 100,
        createdAt: 100,
      );
      await _insertList(
        id: _listD,
        boardId: _boardForeign,
        title: 'Чужая колонка',
        position: 1024,
      );

      await _insertBoard(
        id: _board1,
        ownerId: _ownerId,
        title: 'Первая',
        colorHex: '#0079BF',
        position: 1024,
        createdAt: 100,
      );
      await _insertBoard(
        id: _board2,
        ownerId: _ownerId,
        title: 'Пустая доска',
        colorHex: '#519839',
        position: 2048,
        createdAt: 200,
      );
      await _insertList(
        id: _listB,
        boardId: _board1,
        title: 'Вторая',
        position: 2048,
      );
      await _insertList(
        id: _listA,
        boardId: _board1,
        title: 'Первая',
        position: 1024,
      );

      final result = await _right(repository.listBoardsWithLists(_owner));
      expect(
        [for (final item in result) item.board.id.getOrCrash()],
        [_board1, _board2],
      );
      expect(
        [for (final list in result[0].lists) list.id.getOrCrash()],
        [_listA, _listB],
      );
      expect(result[1].lists, isEmpty);
    });

    test(
      'Scenario: Перенос карточки на другую доску — в непустую и пустую '
      'колонки с сохранением полей и без пересчёта исходной колонки',
      () async {
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Работа',
          colorHex: '#0079BF',
          position: 1024,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Личное',
          colorHex: '#519839',
          position: 2048,
          createdAt: 200,
        );
        await _insertList(
          id: _listA,
          boardId: _board1,
          title: 'Сделать',
          position: 1024,
        );
        await _insertList(
          id: _listB,
          boardId: _board2,
          title: 'План',
          position: 1024,
        );
        await _insertList(
          id: _listC,
          boardId: _board2,
          title: 'Пустая',
          position: 2048,
        );

        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'Задача',
          description: 'Подробности',
          position: 512,
          createdAt: 777,
        );
        await _insertCard(
          id: _cardB,
          listId: _listA,
          title: 'Остаётся',
          description: '',
          position: 1536,
          createdAt: 778,
        );
        await _insertCard(
          id: _cardC,
          listId: _listB,
          title: 'Уже там',
          description: '',
          position: 1024,
          createdAt: 779,
        );
        _expectUnit(
          await repository.updateCardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            color: BoardColor('#0079BF'),
          ),
        );

        // Перенос в непустую колонку другой доски -> position = 2048.0
        _expectUnit(
          await repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            targetBoardId: const UniqueId.fromTrustedString(_board2),
            targetListId: _listBId,
          ),
        );

        expect(
          [for (final c in await _cardsIn(_listA)) (c.id, c.position)],
          [(_cardB, 1536.0)],
        );
        expect(
          [for (final c in await _cardsIn(_listB)) (c.id, c.position)],
          [(_cardC, 1024.0), (_cardA, 2048.0)],
        );
        final moved = await _cardRow(_cardA);
        expect(moved.listId, _listB);
        expect(moved.title, 'Задача');
        expect(moved.description, 'Подробности');
        expect(moved.colorHex, '#0079BF');
        expect(moved.createdAt, 777);

        // Перенос в пустую колонку другой доски -> position = 1024.0
        _expectUnit(
          await repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: const UniqueId.fromTrustedString(_board2),
            cardId: _cardAId,
            targetBoardId: const UniqueId.fromTrustedString(_board2),
            targetListId: _listCId,
          ),
        );
        expect(
          [for (final c in await _cardsIn(_listC)) (c.id, c.position)],
          [(_cardA, 1024.0)],
        );
      },
    );

    test(
      'moveCardToBoard в ту же колонку — строго no-op без записи в БД',
      () async {
        final board = await _twoColumns();
        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'A',
          description: '',
          position: 1024,
          createdAt: 100,
        );
        await _abortAnyUpdate('cards');
        final before = await _dump();

        _expectUnit(
          await repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: board.id,
            cardId: _cardAId,
            targetBoardId: board.id,
            targetListId: _listAId,
          ),
        );
        expect(await _dump(), before);
      },
    );

    test(
      'moveCardToBoard перенумеровывает целевую колонку при переполнении',
      () async {
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: '1',
          colorHex: '#0079BF',
          position: 1024,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: '2',
          colorHex: '#519839',
          position: 2048,
          createdAt: 200,
        );
        await _insertList(
          id: _listA,
          boardId: _board1,
          title: 'Откуда',
          position: 1024,
        );
        await _insertList(
          id: _listB,
          boardId: _board2,
          title: 'Куда',
          position: 1024,
        );
        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'A',
          description: '',
          position: 1024,
          createdAt: 100,
        );
        await _insertCard(
          id: _cardB,
          listId: _listB,
          title: 'Большая',
          description: '',
          position: _hugePosition,
          createdAt: 100,
        );

        _expectUnit(
          await repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            targetBoardId: const UniqueId.fromTrustedString(_board2),
            targetListId: _listBId,
          ),
        );
        await _expectCardPositions(_listB, [(_cardB, 1024), (_cardA, 2048)]);
      },
    );

    test(
      'Scenario: Ошибки владения при переносе между досками (матрица IDOR)',
      () async {
        final graph = await _seedGraph();
        const missingBoard = UniqueId.fromTrustedString(_missingBoard);
        const foreignBoard = UniqueId.fromTrustedString(_boardForeign);
        const missingList = UniqueId.fromTrustedString(_missingList);

        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: missingBoard,
            cardId: graph.ownCard.id,
            targetBoardId: graph.ownBoard.id,
            targetListId: graph.ownList.id,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'missing sourceBoardId',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: foreignBoard,
            cardId: _cardAId,
            targetBoardId: graph.ownBoard.id,
            targetListId: graph.ownList.id,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign sourceBoardId',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: missingBoard,
            targetListId: graph.ownList.id,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'missing targetBoardId',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: foreignBoard,
            targetListId: _listAId,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign targetBoardId',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: graph.ownBoard.id,
            targetListId: missingList,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'missing targetListId',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: graph.ownBoard.id,
            targetListId: graph.secondList.id,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'targetListId belongs to another board',
        );
        await _expectUnchanged(
          () => repository.moveCardToBoard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.secondCard.id,
            targetBoardId: graph.secondList.boardId,
            targetListId: graph.secondList.id,
          ),
          const KanbanFailure.cardNotFound(),
          reason: 'card belongs to another board',
        );
      },
    );
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Копирование карточки', () {
    test(
      'Scenario: Копирование карточки в ту же колонку и на другую доску',
      () async {
        await _insertBoard(
          id: _board1,
          ownerId: _ownerId,
          title: 'Работа',
          colorHex: '#0079BF',
          position: 1024,
          createdAt: 100,
        );
        await _insertBoard(
          id: _board2,
          ownerId: _ownerId,
          title: 'Архив',
          colorHex: '#519839',
          position: 2048,
          createdAt: 200,
        );
        await _insertList(
          id: _listA,
          boardId: _board1,
          title: 'Шаблоны',
          position: 1024,
        );
        await _insertList(
          id: _listB,
          boardId: _board2,
          title: 'Готово',
          position: 1024,
        );
        await _insertCard(
          id: _cardA,
          listId: _listA,
          title: 'Шаблон',
          description: 'Чек\nстрока 2',
          position: 1024,
          createdAt: 500,
        );
        _expectUnit(
          await repository.updateCardColor(
            ownerId: _owner,
            boardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            color: BoardColor('#519839'),
          ),
        );

        // Копирование в ту же колонку
        currentTime = DateTime.utc(2026, 12, 13, 15);
        final sameCopy = await _right(
          repository.copyCard(
            ownerId: _owner,
            sourceBoardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            targetBoardId: const UniqueId.fromTrustedString(_board1),
            targetListId: _listAId,
          ),
        );
        _expectUuidV4(sameCopy.id.getOrCrash());
        expect(sameCopy.id, isNot(_cardAId));
        expect(sameCopy.listId, _listAId);
        expect(sameCopy.title.getOrCrash(), 'Шаблон');
        expect(sameCopy.description.getOrCrash(), 'Чек\nстрока 2');
        expect(sameCopy.color?.getOrCrash(), '#519839');
        expect(sameCopy.position.getOrCrash(), 2048.0);
        expect(sameCopy.createdAt, currentTime);

        // Оригинал не изменился
        final original = await _cardRow(_cardA);
        expect(original.listId, _listA);
        expect(original.position, 1024.0);
        expect(original.createdAt, 500);

        // Копирование на другую доску
        currentTime = DateTime.utc(2026, 12, 13, 16);
        final crossCopy = await _right(
          repository.copyCard(
            ownerId: _owner,
            sourceBoardId: const UniqueId.fromTrustedString(_board1),
            cardId: _cardAId,
            targetBoardId: const UniqueId.fromTrustedString(_board2),
            targetListId: _listBId,
          ),
        );
        expect(crossCopy.id, isNot(_cardAId));
        expect(crossCopy.id, isNot(sameCopy.id));
        expect(crossCopy.listId, _listBId);
        expect(crossCopy.title.getOrCrash(), 'Шаблон');
        expect(crossCopy.description.getOrCrash(), 'Чек\nстрока 2');
        expect(crossCopy.color?.getOrCrash(), '#519839');
        expect(crossCopy.position.getOrCrash(), 1024.0);
        expect(crossCopy.createdAt, currentTime);
      },
    );

    test(
      'Scenario: Ошибки владения при копировании карточки (матрица IDOR)',
      () async {
        final graph = await _seedGraph();
        const missingBoard = UniqueId.fromTrustedString(_missingBoard);
        const foreignBoard = UniqueId.fromTrustedString(_boardForeign);
        const missingList = UniqueId.fromTrustedString(_missingList);

        await _expectUnchanged(
          () => repository.copyCard(
            ownerId: _owner,
            sourceBoardId: foreignBoard,
            cardId: _cardAId,
            targetBoardId: graph.ownBoard.id,
            targetListId: graph.ownList.id,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'foreign sourceBoardId',
        );
        await _expectUnchanged(
          () => repository.copyCard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: missingBoard,
            targetListId: graph.ownList.id,
          ),
          const KanbanFailure.boardNotFound(),
          reason: 'missing targetBoardId',
        );
        await _expectUnchanged(
          () => repository.copyCard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.ownCard.id,
            targetBoardId: graph.ownBoard.id,
            targetListId: missingList,
          ),
          const KanbanFailure.listNotFound(),
          reason: 'missing targetListId',
        );
        await _expectUnchanged(
          () => repository.copyCard(
            ownerId: _owner,
            sourceBoardId: graph.ownBoard.id,
            cardId: graph.secondCard.id,
            targetBoardId: graph.secondList.boardId,
            targetListId: graph.secondList.id,
          ),
          const KanbanFailure.cardNotFound(),
          reason: 'card belongs to another board',
        );
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Виртуальная доска «Сегодня»', () {
    test('Scenario: Пустое состояние — пусто при отсутствии колонок и карточек '
        '«В работе»', () async {
      final board = await _createBoard();
      await _createList(boardId: board.id);
      final emptyInProgress = await _createList(
        boardId: board.id,
        title: 'В работе',
      );
      final doneList = await _createList(boardId: board.id, title: 'Готово');
      await _createCard(
        boardId: board.id,
        listId: doneList.id,
        title: 'Сделано',
      );
      expect(emptyInProgress.title.getOrCrash(), 'В работе');

      final today = _requireRight(
        await repository.watchTodayBoard(_owner).first,
      );
      expect(today.isEmpty, isTrue);
    });

    test('Scenario: Проекция задач «В работе» — порядок досок и карточек, '
        'кириллическое сравнение без учёта регистра, объединение колонок и '
        'защита от IDOR', () async {
      await _insertUser(_otherOwnerId);
      await _insertBoard(
        id: _boardForeign,
        ownerId: _otherOwnerId,
        title: 'Чужая',
        colorHex: '#0079BF',
        createdAt: 10,
      );
      await _insertList(
        id: _listA,
        boardId: _boardForeign,
        title: 'В работе',
        position: 1024,
      );
      await _insertCard(
        id: _cardA,
        listId: _listA,
        title: 'Чужая задача',
        description: '',
        position: 1024,
        createdAt: 11,
      );

      final boardThird = await _createBoard(title: 'Идеи', colorHex: '#89609E');
      await _createList(boardId: boardThird.id, title: 'В работе');
      final boardSecond = await _createBoard(title: 'Личное');
      final personalInProgress = await _createList(
        boardId: boardSecond.id,
        title: '  в работе ',
      );
      await _createCard(
        boardId: boardSecond.id,
        listId: personalInProgress.id,
        title: 'Купить молоко',
      );

      final boardFirst = await _createBoard(colorHex: '#0079BF');
      final workInProgress1 = await _createList(
        boardId: boardFirst.id,
        title: 'В работе',
      );
      final workInProgress2 = await _createList(
        boardId: boardFirst.id,
        title: 'В РАБОТЕ',
      );
      await _createCard(
        boardId: boardFirst.id,
        listId: workInProgress1.id,
        title: 'Отчёт 1',
      );
      await _createCard(
        boardId: boardFirst.id,
        listId: workInProgress1.id,
        title: 'Отчёт 2',
      );
      await _createCard(
        boardId: boardFirst.id,
        listId: workInProgress2.id,
        title: 'Срочно',
      );

      final today = _requireRight(
        await repository.watchTodayBoard(_owner).first,
      );
      expect(today.columns.map((c) => c.board.title.getOrCrash()).toList(), [
        'Работа',
        'Личное',
      ]);
      expect(today.columns[0].cards.map((c) => c.title.getOrCrash()).toList(), [
        'Отчёт 1',
        'Отчёт 2',
        'Срочно',
      ]);
      expect(today.columns[1].cards.map((c) => c.title.getOrCrash()).toList(), [
        'Купить молоко',
      ]);

      final transferTargets = _requireRight(
        await repository.listBoardsWithLists(_owner),
      );
      expect(transferTargets.map((b) => b.board.title.getOrCrash()).toList(), [
        'Работа',
        'Личное',
        'Идеи',
      ]);
    });

    test('Scenario: Автоматическая синхронизация — реактивно обновляется при '
        'мутациях карточек, колонок и досок', () async {
      final work = await _createBoard(colorHex: '#0079BF');
      final todo = await _createList(boardId: work.id);
      final inProgress = await _createList(boardId: work.id, title: 'В работе');
      final card = await _createCard(
        boardId: work.id,
        listId: todo.id,
        title: 'Подготовить релиз',
      );

      final events = _Events(repository.watchTodayBoard(_owner));
      addTearDown(events.close);

      expect(_requireRight(await events.next()).isEmpty, isTrue);

      await repository.moveCard(
        ownerId: _owner,
        boardId: work.id,
        cardId: card.id,
        targetListId: inProgress.id,
        targetIndex: 0,
      );
      final afterMoveIn = _requireRight(await events.next());
      expect(afterMoveIn.columns, hasLength(1));
      expect(
        afterMoveIn.columns.single.cards.single.title.getOrCrash(),
        'Подготовить релиз',
      );

      await repository.updateCardColor(
        ownerId: _owner,
        boardId: work.id,
        cardId: card.id,
        color: BoardColor('#D29034'),
      );
      final afterColor = _requireRight(await events.next());
      expect(
        afterColor.columns.single.cards.single.color?.getOrCrash(),
        '#D29034',
      );

      await repository.renameList(
        ownerId: _owner,
        boardId: work.id,
        listId: inProgress.id,
        title: ListTitle('Пауза'),
      );
      expect(_requireRight(await events.next()).isEmpty, isTrue);

      // Переименование обратно в «В работе», создание второй доски с
      // «В работе», проверка moveCardToBoard, copyCard, reorderBoards,
      // deleteCard, deleteBoard.
      await repository.renameList(
        ownerId: _owner,
        boardId: work.id,
        listId: inProgress.id,
        title: ListTitle('В работе'),
      );
      expect(
        _requireRight(await events.next()).columns.single.cards.single.title
            .getOrCrash(),
        'Подготовить релиз',
      );

      final second = await _createBoard(title: 'Дом');
      expect(_requireRight(await events.next()).columns, hasLength(1));
      final secondInProgress = await _createList(
        boardId: second.id,
        title: 'В работе',
      );
      expect(_requireRight(await events.next()).columns, hasLength(1));

      await repository.copyCard(
        ownerId: _owner,
        sourceBoardId: work.id,
        cardId: card.id,
        targetBoardId: second.id,
        targetListId: secondInProgress.id,
      );
      final afterCopy = _requireRight(await events.next());
      expect(
        afterCopy.columns.map((c) => c.board.title.getOrCrash()).toList(),
        ['Дом', 'Работа'],
      );
      expect(afterCopy.columns[0].cards, hasLength(1));
      expect(afterCopy.columns[1].cards, hasLength(1));

      await repository.reorderBoards(
        ownerId: _owner,
        boardId: work.id,
        targetIndex: 0,
      );
      final afterReorder = _requireRight(await events.next());
      expect(
        afterReorder.columns.map((c) => c.board.title.getOrCrash()).toList(),
        ['Работа', 'Дом'],
      );

      final secondCard = afterReorder.columns[1].cards.single;
      await repository.moveCardToBoard(
        ownerId: _owner,
        sourceBoardId: second.id,
        cardId: secondCard.id,
        targetBoardId: work.id,
        targetListId: todo.id,
      );
      final afterMoveOut = _requireRight(await events.next());
      expect(
        afterMoveOut.columns.map((c) => c.board.title.getOrCrash()).toList(),
        ['Работа'],
      );

      await repository.deleteCard(
        ownerId: _owner,
        boardId: work.id,
        cardId: card.id,
      );
      expect(_requireRight(await events.next()).isEmpty, isTrue);

      await repository.createCard(
        ownerId: _owner,
        boardId: second.id,
        listId: secondInProgress.id,
        title: CardTitle('Перед удалением'),
        description: CardDescription(''),
      );
      expect(_requireRight(await events.next()).columns, hasLength(1));

      await repository.deleteBoard(ownerId: _owner, boardId: second.id);
      expect(_requireRight(await events.next()).isEmpty, isTrue);
    });

    test('KanbanDao.findCardsByListIds и watchTodaySnapshot не читают карточки '
        'других колонок', () async {
      final dao = database.kanbanDao;
      expect(await dao.findCardsByListIds(const <String>[]), isEmpty);

      final work = await _createBoard(colorHex: '#0079BF');
      final todo = await _createList(boardId: work.id);
      final inProgress = await _createList(boardId: work.id, title: 'В работе');
      await _createCard(
        boardId: work.id,
        listId: todo.id,
        title: 'Посторонняя задача',
      );
      await _createCard(
        boardId: work.id,
        listId: inProgress.id,
        title: 'Целевая задача',
      );

      final subset = await dao.findCardsByListIds([inProgress.id.getOrCrash()]);
      expect(subset.map((c) => c.title).toList(), ['Целевая задача']);

      final snapshot = await dao
          .watchTodaySnapshot(
            _owner.getOrCrash(),
            matchesListTitle: TodayBoardRules.isInProgressListTitle,
          )
          .first;
      expect(snapshot.lists.map((l) => l.title).toList(), ['В работе']);
      expect(snapshot.cards.map((c) => c.title).toList(), ['Целевая задача']);
    });
  });

  group('openspec/specs/kanban/cards.md — '
      'Requirement: Чек-лист подзадач и прогресс', () {
    test('CRUD пунктов чек-листа: append 1024/2048, переключение, '
        'обновление заголовка, удаление без пересчёта позиций и перенумерация '
        '< 0.001', () async {
      final board = await _createBoard();
      final list = await _createList(boardId: board.id);
      final card = await _createCard(boardId: board.id, listId: list.id);

      final first = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: ChecklistItemTitle('Сборка'),
        ),
      );
      final second = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: ChecklistItemTitle('Тесты'),
        ),
      );
      final third = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: ChecklistItemTitle('Документация'),
        ),
      );

      _expectUuidV4(first.id.getOrCrash());
      expect(first.position.getOrCrash(), 1024);
      expect(second.position.getOrCrash(), 2048);
      expect(third.position.getOrCrash(), 3072);
      expect(first.isCompleted, isFalse);

      _expectUnit(
        await repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          itemId: first.id,
          isCompleted: true,
        ),
      );
      _expectUnit(
        await repository.updateChecklistItemTitle(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          itemId: third.id,
          title: ChecklistItemTitle('Обновить PDF'),
        ),
      );
      _expectUnit(
        await repository.deleteChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          itemId: second.id,
        ),
      );

      final detail = await _readDetail(board.id);
      final loadedCard = detail.lists.single.cards.single;
      expect(
        loadedCard.checklistItems
            .map(
              (item) => (
                item.id,
                item.title.getOrCrash(),
                item.isCompleted,
                item.position.getOrCrash(),
              ),
            )
            .toList(),
        [
          (first.id, 'Сборка', true, 1024.0),
          (third.id, 'Обновить PDF', false, 3072.0),
        ],
      );
      expect(loadedCard.checklistProgress.label, '1/2');

      // Non-finite / overflow trigger: put item near double limit -> append
      // renumbers all items to 1024, 2048, ... and appends 3072.
      await database.kanbanDao.updateChecklistItemPosition(
        itemId: third.id.getOrCrash(),
        position: double.maxFinite,
      );
      final appended = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: ChecklistItemTitle('После перенумерации'),
        ),
      );
      expect(appended.position.getOrCrash(), 3072.0);
      final afterRenumber = await database.kanbanDao.findChecklistItemsByCard(
        card.id.getOrCrash(),
      );
      expect(
        [for (final row in afterRenumber) row.position],
        [1024.0, 2048.0, 3072.0],
      );
    });

    test('Scenario: Защита от IDOR и каскадное удаление чек-листа', () async {
      final graph = await _seedGraph();
      final ownItem = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
          title: ChecklistItemTitle('Свой пункт'),
        ),
      );
      const missingBoard = UniqueId.fromTrustedString(_missingBoard);
      const foreignBoard = UniqueId.fromTrustedString(_boardForeign);
      const missingCard = UniqueId.fromTrustedString(_missingCard);
      const foreignCard = UniqueId.fromTrustedString(_cardA);
      const missingItem = UniqueId.fromTrustedString(
        'dddddddd-dddd-4ddd-8ddd-dddddddd0fff',
      );

      await _expectUnchanged(
        () => repository.addChecklistItem(
          ownerId: _owner,
          boardId: foreignBoard,
          cardId: foreignCard,
          title: ChecklistItemTitle('Чужой'),
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'add on foreign board',
      );
      await _expectUnchanged(
        () => repository.addChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.secondCard.id,
          title: ChecklistItemTitle('Другая доска'),
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'add on card from another board',
      );
      await _expectUnchanged(
        () => repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: missingBoard,
          cardId: graph.ownCard.id,
          itemId: ownItem.id,
          isCompleted: true,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'toggle on missing board',
      );
      await _expectUnchanged(
        () => repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: missingCard,
          itemId: ownItem.id,
          isCompleted: true,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'toggle on missing card',
      );
      await _expectUnchanged(
        () => repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
          itemId: missingItem,
          isCompleted: true,
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'toggle missing item',
      );
      await _expectUnchanged(
        () => repository.updateChecklistItemTitle(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
          itemId: missingItem,
          title: ChecklistItemTitle('Новое'),
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'update missing item',
      );
      await _expectUnchanged(
        () => repository.deleteChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
          itemId: missingItem,
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'delete missing item',
      );

      // Item belonging to another card -> checklistItemNotFound
      final anotherCard = await _createCard(
        boardId: graph.ownBoard.id,
        listId: graph.ownList.id,
        title: 'Вторая карточка',
      );
      await _expectUnchanged(
        () => repository.deleteChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: anotherCard.id,
          itemId: ownItem.id,
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'item on another card',
      );

      // Cascade delete with card
      _expectUnit(
        await repository.deleteCard(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
        ),
      );
      expect(await _count('card_checklist_items'), 0);
    });

    test('Scenario: Перенос и копирование карточки с чек-листом — '
        'moveCard, moveCardToBoard и copyCard', () async {
      final boardA = await _createBoard(title: 'Доска А');
      final listA1 = await _createList(boardId: boardA.id, title: 'Колонка 1');
      final listA2 = await _createList(boardId: boardA.id, title: 'Колонка 2');
      final boardB = await _createBoard(title: 'Доска Б');
      final listB1 = await _createList(boardId: boardB.id, title: 'Готово');

      final card = await _createCard(
        boardId: boardA.id,
        listId: listA1.id,
        title: 'Шаблон',
      );
      final i1 = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: boardA.id,
          cardId: card.id,
          title: ChecklistItemTitle('Шаг 1'),
        ),
      );
      final i2 = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: boardA.id,
          cardId: card.id,
          title: ChecklistItemTitle('Шаг 2'),
        ),
      );
      _expectUnit(
        await repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: boardA.id,
          cardId: card.id,
          itemId: i1.id,
          isCompleted: true,
        ),
      );

      // copyCard clones items with new UUID v4 ids & preserved completion.
      final copied = _requireRight(
        await repository.copyCard(
          ownerId: _owner,
          sourceBoardId: boardA.id,
          cardId: card.id,
          targetBoardId: boardB.id,
          targetListId: listB1.id,
        ),
      );
      expect(copied.id, isNot(card.id));
      expect(copied.checklistItems, hasLength(2));
      expect(copied.checklistItems[0].id, isNot(i1.id));
      expect(copied.checklistItems[1].id, isNot(i2.id));
      _expectUuidV4(copied.checklistItems[0].id.getOrCrash());
      _expectUuidV4(copied.checklistItems[1].id.getOrCrash());
      expect(copied.checklistItems[0].cardId, copied.id);
      expect(copied.checklistItems[0].title.getOrCrash(), 'Шаг 1');
      expect(copied.checklistItems[0].isCompleted, isTrue);
      expect(copied.checklistItems[1].title.getOrCrash(), 'Шаг 2');
      expect(copied.checklistItems[1].isCompleted, isFalse);

      // Modifying original checklist does not affect copied card.
      _expectUnit(
        await repository.deleteChecklistItem(
          ownerId: _owner,
          boardId: boardA.id,
          cardId: card.id,
          itemId: i2.id,
        ),
      );
      final detailBAfterCopy = await _readDetail(boardB.id);
      expect(
        detailBAfterCopy.lists.single.cards.single.checklistItems,
        hasLength(2),
      );

      // moveCard inside board preserves checklist.
      _expectUnit(
        await repository.moveCard(
          ownerId: _owner,
          boardId: boardA.id,
          cardId: card.id,
          targetListId: listA2.id,
          targetIndex: 0,
        ),
      );
      final detailAAfterMove = await _readDetail(boardA.id);
      expect(
        detailAAfterMove.lists[1].cards.single.checklistItems.single.id,
        i1.id,
      );

      // moveCardToBoard preserves checklist.
      _expectUnit(
        await repository.moveCardToBoard(
          ownerId: _owner,
          sourceBoardId: boardA.id,
          cardId: card.id,
          targetBoardId: boardB.id,
          targetListId: listB1.id,
        ),
      );
      final detailBFinal = await _readDetail(boardB.id);
      expect(detailBFinal.lists.single.cards, hasLength(2));
      expect(
        detailBFinal.lists.single.cards.last.checklistItems.single.id,
        i1.id,
      );
    });

    test('watchBoard и watchTodayBoard реактивно обновляются при мутациях '
        'чек-листа и включают card_checklist_items в readsFrom', () async {
      final board = await _createBoard();
      final inProgress = await _createList(
        boardId: board.id,
        title: 'В работе',
      );
      final card = await _createCard(
        boardId: board.id,
        listId: inProgress.id,
        title: 'Реактивная задача',
      );

      final boardEvents = _Events(
        repository.watchBoard(ownerId: _owner, boardId: board.id),
      );
      final todayEvents = _Events(repository.watchTodayBoard(_owner));
      addTearDown(() async {
        await boardEvents.close();
        await todayEvents.close();
      });

      final initialBoard = _requireRight(await boardEvents.next());
      final initialToday = _requireRight(await todayEvents.next());
      expect(initialBoard.lists.single.cards.single.checklistItems, isEmpty);
      expect(initialToday.columns.single.cards.single.checklistItems, isEmpty);

      final item = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          title: ChecklistItemTitle('Пункт'),
        ),
      );
      final afterAddBoard = _requireRight(await boardEvents.next());
      final afterAddToday = _requireRight(await todayEvents.next());
      expect(
        afterAddBoard.lists.single.cards.single.checklistProgress.label,
        '0/1',
      );
      expect(
        afterAddToday.columns.single.cards.single.checklistProgress.label,
        '0/1',
      );

      _expectUnit(
        await repository.toggleChecklistItem(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          itemId: item.id,
          isCompleted: true,
        ),
      );
      final afterToggleBoard = _requireRight(await boardEvents.next());
      final afterToggleToday = _requireRight(await todayEvents.next());
      expect(
        afterToggleBoard.lists.single.cards.single.checklistProgress.label,
        '1/1',
      );
      expect(
        afterToggleToday.columns.single.cards.single.checklistProgress.label,
        '1/1',
      );
    });

    test('Scenario: Создание карточки сразу с чек-листом — атомарность, '
        'позиции 1024/2048/3072, статусы и откат при сбое', () async {
      final board = await _createBoard();
      final inProgress = await _createList(
        boardId: board.id,
        title: 'В работе',
      );

      final created = _requireRight(
        await repository.createCard(
          ownerId: _owner,
          boardId: board.id,
          listId: inProgress.id,
          title: CardTitle('Релиз 1.7'),
          description: CardDescription('Описание'),
          checklistItems: [
            ChecklistItemDraft(
              title: ChecklistItemTitle('Сборка'),
              isCompleted: true,
            ),
            ChecklistItemDraft(title: ChecklistItemTitle('Тесты')),
            ChecklistItemDraft(
              title: ChecklistItemTitle('PDF'),
              isCompleted: true,
            ),
          ],
        ),
      );

      expect(created.checklistItems, hasLength(3));
      expect(
        created.checklistItems
            .map(
              (e) => (
                e.title.getOrCrash(),
                e.isCompleted,
                e.position.getOrCrash(),
              ),
            )
            .toList(),
        [
          ('Сборка', true, 1024.0),
          ('Тесты', false, 2048.0),
          ('PDF', true, 3072.0),
        ],
      );
      expect(created.checklistProgress.label, '2/3');
      for (final item in created.checklistItems) {
        _expectUuidV4(item.id.getOrCrash());
        expect(item.cardId, created.id);
      }

      final detail = await _readDetail(board.id);
      expect(
        detail.lists.single.cards.single.checklistItems,
        created.checklistItems,
      );

      final today = _requireRight(
        await repository.watchTodayBoard(_owner).first,
      );
      expect(
        today.columns.single.cards.single.checklistItems,
        created.checklistItems,
      );

      // Atomic rollback: abort on the 2nd checklist insert -> card is also
      // rolled back.
      await database.customStatement(
        'CREATE TABLE item_insert_tally (n INTEGER NOT NULL)',
      );
      await database.customStatement(
        'INSERT INTO item_insert_tally (n) VALUES (0)',
      );
      await database.customStatement(
        'CREATE TRIGGER abort_second_checklist_insert '
        'BEFORE INSERT ON card_checklist_items '
        'BEGIN '
        'UPDATE item_insert_tally SET n = n + 1; '
        'SELECT CASE '
        'WHEN (SELECT n FROM item_insert_tally) >= 2 '
        "THEN RAISE(ABORT, 'checklist insert failed') "
        'END; '
        'END',
      );

      final beforeDump = await _dump();
      final failed = await repository.createCard(
        ownerId: _owner,
        boardId: board.id,
        listId: inProgress.id,
        title: CardTitle('Несохранённая'),
        description: CardDescription(''),
        checklistItems: [
          ChecklistItemDraft(title: ChecklistItemTitle('Первый')),
          ChecklistItemDraft(title: ChecklistItemTitle('Второй')),
        ],
      );
      expect(
        failed,
        const Left<KanbanFailure, KanbanCard>(KanbanFailure.databaseFailure()),
      );
      expect(await _dump(), beforeDump);
    });

    test('Scenario: Перестановка пунктов чек-листа — начало/середина/конец, '
        'перенумерация < 0.001, no-op, откат и защита от IDOR', () async {
      final graph = await _seedGraph();
      final card = await _createCard(
        boardId: graph.ownBoard.id,
        listId: graph.ownList.id,
        title: 'Сортируемая',
      );
      final a = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          title: ChecklistItemTitle('A'),
        ),
      );
      final b = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          title: ChecklistItemTitle('B'),
        ),
      );
      final c = _requireRight(
        await repository.addChecklistItem(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          title: ChecklistItemTitle('C'),
        ),
      );

      // Move C before A (targetIndex = 0) -> 512.0, order C, A, B.
      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: c.id,
          targetIndex: 0,
        ),
      );
      var rows = await database.kanbanDao.findChecklistItemsByCard(
        card.id.getOrCrash(),
      );
      expect(
        [for (final r in rows) (r.id, r.position)],
        [
          (c.id.getOrCrash(), 512.0),
          (a.id.getOrCrash(), 1024.0),
          (b.id.getOrCrash(), 2048.0),
        ],
      );

      // Move C between A and B (targetIndex = 1 in [A, B]) -> 1536.0,
      // order A, C, B.
      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: c.id,
          targetIndex: 1,
        ),
      );
      rows = await database.kanbanDao.findChecklistItemsByCard(
        card.id.getOrCrash(),
      );
      expect(
        [for (final r in rows) (r.id, r.position)],
        [
          (a.id.getOrCrash(), 1024.0),
          (c.id.getOrCrash(), 1536.0),
          (b.id.getOrCrash(), 2048.0),
        ],
      );

      // Move A to end (targetIndex = 2 in [C, B]) -> 3072.0, order C, B, A.
      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: a.id,
          targetIndex: 2,
        ),
      );
      rows = await database.kanbanDao.findChecklistItemsByCard(
        card.id.getOrCrash(),
      );
      expect(
        [for (final r in rows) (r.id, r.position)],
        [
          (c.id.getOrCrash(), 1536.0),
          (b.id.getOrCrash(), 2048.0),
          (a.id.getOrCrash(), 3072.0),
        ],
      );

      // Strict no-op when targetIndex == sourceIndex (no UPDATE allowed).
      await _abortAnyUpdate('card_checklist_items');
      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: b.id,
          targetIndex: 1,
        ),
      );
      await database.customStatement('DROP TRIGGER abort_any_update');

      // Out of range targetIndex -> databaseFailure without DB changes.
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: c.id,
          targetIndex: 5,
        ),
        const KanbanFailure.databaseFailure(),
        reason: 'targetIndex out of range',
      );

      // Renumbering when first < 0.002 on prepend (C -> 0.001, A -> 0).
      await database.kanbanDao.updateChecklistItemPosition(
        itemId: c.id.getOrCrash(),
        position: 0.001,
      );
      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: a.id,
          targetIndex: 0,
        ),
      );
      rows = await database.kanbanDao.findChecklistItemsByCard(
        card.id.getOrCrash(),
      );
      expect(
        [for (final r in rows) (r.id, r.position)],
        [
          (a.id.getOrCrash(), 512.0),
          (c.id.getOrCrash(), 1024.0),
          (b.id.getOrCrash(), 2048.0),
        ],
      );

      // IDOR matrix.
      const missingBoard = UniqueId.fromTrustedString(_missingBoard);
      const foreignBoard = UniqueId.fromTrustedString(_boardForeign);
      const missingCard = UniqueId.fromTrustedString(_missingCard);
      const missingItem = UniqueId.fromTrustedString(
        'dddddddd-dddd-4ddd-8ddd-dddddddd0fff',
      );
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: foreignBoard,
          cardId: card.id,
          itemId: a.id,
          targetIndex: 1,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'foreign board',
      );
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: missingBoard,
          cardId: card.id,
          itemId: a.id,
          targetIndex: 1,
        ),
        const KanbanFailure.boardNotFound(),
        reason: 'missing board',
      );
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: missingCard,
          itemId: a.id,
          targetIndex: 1,
        ),
        const KanbanFailure.cardNotFound(),
        reason: 'missing card',
      );
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: graph.ownCard.id,
          itemId: a.id,
          targetIndex: 0,
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'item on another card',
      );
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: missingItem,
          targetIndex: 0,
        ),
        const KanbanFailure.checklistItemNotFound(),
        reason: 'missing item',
      );

      // Transaction rollback when renumber fails mid-way.
      await database.kanbanDao.updateChecklistItemPosition(
        itemId: a.id.getOrCrash(),
        position: 0.001,
      );
      await _abortOnSecondUpdate('card_checklist_items');
      await _expectUnchanged(
        () => repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: graph.ownBoard.id,
          cardId: card.id,
          itemId: b.id,
          targetIndex: 0,
        ),
        const KanbanFailure.databaseFailure(),
        reason: 'partial renumber rollback',
      );
    });

    test('watchBoard и watchTodayBoard реактивно обновляются при '
        'reorderChecklistItems', () async {
      final board = await _createBoard();
      final inProgress = await _createList(
        boardId: board.id,
        title: 'В работе',
      );
      final card = _requireRight(
        await repository.createCard(
          ownerId: _owner,
          boardId: board.id,
          listId: inProgress.id,
          title: CardTitle('Реактивная сортировка'),
          description: CardDescription(''),
          checklistItems: [
            ChecklistItemDraft(title: ChecklistItemTitle('Первый')),
            ChecklistItemDraft(title: ChecklistItemTitle('Второй')),
          ],
        ),
      );
      final boardEvents = _Events(
        repository.watchBoard(ownerId: _owner, boardId: board.id),
      );
      final todayEvents = _Events(repository.watchTodayBoard(_owner));
      addTearDown(() async {
        await boardEvents.close();
        await todayEvents.close();
      });

      await boardEvents.next();
      await todayEvents.next();

      _expectUnit(
        await repository.reorderChecklistItems(
          ownerId: _owner,
          boardId: board.id,
          cardId: card.id,
          itemId: card.checklistItems[1].id,
          targetIndex: 0,
        ),
      );

      final nextBoard = _requireRight(await boardEvents.next());
      final nextToday = _requireRight(await todayEvents.next());
      expect(
        nextBoard.lists.single.cards.single.checklistItems
            .map((e) => e.title.getOrCrash())
            .toList(),
        ['Второй', 'Первый'],
      );
      expect(
        nextToday.columns.single.cards.single.checklistItems
            .map((e) => e.title.getOrCrash())
            .toList(),
        ['Второй', 'Первый'],
      );
    });
  });
}

const _missingCard = 'cccccccc-cccc-4ccc-8ccc-cccccccc0fff';

Future<Board> _boardWithColumns(List<(String, String, num)> columns) async {
  final board = await _createBoard();
  final boardId = board.id.getOrCrash();
  for (final (id, title, position) in columns) {
    await _insertList(
      id: id,
      boardId: boardId,
      title: title,
      position: position.toDouble(),
    );
  }
  return board;
}

Future<Board> _twoColumns() {
  return _boardWithColumns([
    (_listA, 'Первая', 1024),
    (_listB, 'Вторая', 2048),
  ]);
}

Future<Board> _columnWithCards(
  List<(String, String, String, num, int)> cards,
) async {
  final board = await _boardWithColumns([(_listA, 'Колонка', 1024)]);
  for (final (id, title, description, position, createdAt) in cards) {
    await _insertCard(
      id: id,
      listId: _listA,
      title: title,
      description: description,
      position: position.toDouble(),
      createdAt: createdAt,
    );
  }
  return board;
}

Future<void> _expectListPositions(
  String boardId,
  List<(String, num)> expected,
) async {
  final rows = await _listsOn(boardId);
  expect(
    [for (final row in rows) (row.id, row.position)],
    [for (final (id, position) in expected) (id, position.toDouble())],
  );
}

Future<void> _expectCardPositions(
  String listId,
  List<(String, num)> expected,
) async {
  final rows = await _cardsIn(listId);
  expect(
    [for (final row in rows) (row.id, row.position)],
    [for (final (id, position) in expected) (id, position.toDouble())],
  );
}

Future<void> _abortAnyUpdate(String table) {
  final sqlTable = switch (table) {
    'boards' || 'board_lists' || 'cards' || 'card_checklist_items' => table,
    _ => throw ArgumentError.value(table, 'table'),
  };
  return database.customStatement(
    'CREATE TRIGGER abort_any_update BEFORE UPDATE ON $sqlTable '
    "BEGIN SELECT RAISE(ABORT, 'update failed'); END",
  );
}

Future<void> _abortOnSecondUpdate(String table) async {
  final sqlTable = switch (table) {
    'boards' || 'board_lists' || 'cards' || 'card_checklist_items' => table,
    _ => throw ArgumentError.value(table, 'table'),
  };
  await database.customStatement(
    'CREATE TABLE update_tally (n INTEGER NOT NULL)',
  );
  await database.customStatement('INSERT INTO update_tally (n) VALUES (0)');
  await database.customStatement(
    'CREATE TRIGGER abort_second_update BEFORE UPDATE ON $sqlTable '
    'BEGIN '
    'UPDATE update_tally SET n = n + 1; '
    'SELECT CASE '
    'WHEN (SELECT n FROM update_tally) >= 2 '
    "THEN RAISE(ABORT, 'update failed') "
    'END; '
    'END',
  );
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
  double position = 1024,
}) {
  return database
      .into(database.boards)
      .insert(
        db.BoardsCompanion.insert(
          id: id,
          ownerId: ownerId,
          title: title,
          colorHex: colorHex,
          position: Value(position),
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

Future<db.BoardList> _listRow(String id) {
  return (database.select(
    database.boardLists,
  )..where((row) => row.id.equals(id))).getSingle();
}

Future<List<String>> _rawIds(String table) async {
  final sql = switch (table) {
    'boards' => 'SELECT id FROM boards ORDER BY id',
    'board_lists' => 'SELECT id FROM board_lists ORDER BY id',
    'cards' => 'SELECT id FROM cards ORDER BY id',
    _ => throw ArgumentError.value(table, 'table'),
  };
  final rows = await database.customSelect(sql).get();
  return [for (final row in rows) row.read<String>('id')];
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
    'card_checklist_items' => 'SELECT COUNT(*) AS c FROM card_checklist_items',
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
  final items = await (database.select(
    database.cardChecklistItems,
  )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
  final buffer = StringBuffer();
  for (final row in boards) {
    buffer.writeln(
      'b|${row.id}|${row.ownerId}|${row.title}|${row.colorHex}|'
      '${row.position}|${row.createdAt}',
    );
  }
  for (final row in lists) {
    buffer.writeln(
      'l|${row.id}|${row.boardId}|${row.title}|${row.position}|'
      '${row.colorHex}',
    );
  }
  for (final row in cards) {
    buffer.writeln(
      'c|${row.id}|${row.listId}|${row.title}|${row.description}|'
      '${row.position}|${row.colorHex}|${row.createdAt}',
    );
  }
  for (final row in items) {
    buffer.writeln(
      'i|${row.id}|${row.cardId}|${row.title}|${row.isCompleted}|'
      '${row.position}',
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

void _expectUnit(Either<KanbanFailure, Unit> either) {
  expect(either, const Right<KanbanFailure, Unit>(unit));
}

final class _OwnedGraph {
  new({
    required this.ownBoard,
    required this.ownList,
    required this.ownCard,
    required this.secondList,
    required this.secondCard,
  });

  final Board ownBoard;
  final BoardList ownList;
  final KanbanCard ownCard;
  final BoardList secondList;
  final KanbanCard secondCard;
}

Future<_OwnedGraph> _seedGraph() async {
  await _insertUser(_otherOwnerId);
  final ownBoard = await _createBoard(title: 'Своя');
  final ownList = await _createList(boardId: ownBoard.id, title: 'Здесь');
  final ownCard = await _createCard(
    boardId: ownBoard.id,
    listId: ownList.id,
    title: 'Своя карточка',
    description: 'своя',
  );
  final secondBoard = await _createBoard(title: 'Вторая');
  final secondList = await _createList(boardId: secondBoard.id, title: 'Там');
  final secondCard = await _createCard(
    boardId: secondBoard.id,
    listId: secondList.id,
    title: 'Чужая карточка',
    description: 'не трогать',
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
  await _insertCard(
    id: _cardA,
    listId: _listA,
    title: 'Карточка чужой доски',
    description: 'stay',
    position: 1024,
    createdAt: 5,
  );
  return _OwnedGraph(
    ownBoard: ownBoard,
    ownList: ownList,
    ownCard: ownCard,
    secondList: secondList,
    secondCard: secondCard,
  );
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
