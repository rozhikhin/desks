import 'package:drift/drift.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/database/tables.dart';

part 'kanban_dao.g.dart';

/// One consistent read of a board, its columns, and its cards.
///
/// [lists] are `position ASC, id ASC`. [cards] are `position ASC, id ASC`
/// across the board; callers group them by [Card.listId].
final class KanbanBoardSnapshot {
  /// [board] is the owned row. [lists] and [cards] belong to it.
  const new({required this.board, required this.lists, required this.cards});

  /// Owned board row.
  final Board board;

  /// Columns of [board], `position ASC, id ASC`.
  final List<BoardList> lists;

  /// Cards on those columns, `position ASC, id ASC`.
  final List<Card> cards;
}

/// Reads and writes `boards`, `board_lists`, and `cards`.
@DriftAccessor(tables: [Boards, BoardLists, Cards])
class KanbanDao extends DatabaseAccessor<AppDatabase> with _$KanbanDaoMixin {
  /// [attachedDatabase] is the open application database.
  new(super.attachedDatabase);

  /// Boards of [ownerId], `created_at DESC, id ASC`.
  Stream<List<Board>> watchBoardsByOwner(String ownerId) {
    final query = select(boards)
      ..where((row) => row.ownerId.equals(ownerId))
      ..orderBy([
        (row) =>
            OrderingTerm(expression: row.createdAt, mode: OrderingMode.desc),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.watch();
  }

  /// Inserts [entry] into `boards`.
  Future<void> insertBoard(BoardsCompanion entry) async {
    await into(boards).insert(entry);
  }

  /// Board [boardId] owned by [ownerId], if that row exists.
  Future<Board?> findBoardForOwner({
    required String ownerId,
    required String boardId,
  }) {
    final query = select(boards)
      ..where((row) => row.id.equals(boardId) & row.ownerId.equals(ownerId));
    return query.getSingleOrNull();
  }

  /// Columns of [boardId], `position ASC, id ASC`.
  Future<List<BoardList>> findListsByBoard(String boardId) {
    final query = select(boardLists)
      ..where((row) => row.boardId.equals(boardId))
      ..orderBy([
        (row) => OrderingTerm(expression: row.position),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.get();
  }

  /// Inserts [entry] into `board_lists`.
  Future<void> insertList(BoardListsCompanion entry) async {
    await into(boardLists).insert(entry);
  }

  /// Sets `position` of column [listId]. Used when appending renumbers.
  Future<void> updateListPosition({
    required String listId,
    required double position,
  }) async {
    await (update(boardLists)..where((row) => row.id.equals(listId))).write(
      BoardListsCompanion(position: Value(position)),
    );
  }

  /// Column [listId] on [boardId], if that row exists.
  Future<BoardList?> findListOnBoard({
    required String boardId,
    required String listId,
  }) {
    final query = select(boardLists)
      ..where((row) => row.id.equals(listId) & row.boardId.equals(boardId));
    return query.getSingleOrNull();
  }

  /// Cards of [listId], `position ASC, id ASC`.
  Future<List<Card>> findCardsByList(String listId) {
    final query = select(cards)
      ..where((row) => row.listId.equals(listId))
      ..orderBy([
        (row) => OrderingTerm(expression: row.position),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.get();
  }

  /// Cards on [boardId], joined through `board_lists`.
  ///
  /// Order is `cards.position ASC, cards.id ASC`.
  Future<List<Card>> findCardsByBoard(String boardId) {
    final query =
        select(
            cards,
          ).join([innerJoin(boardLists, boardLists.id.equalsExp(cards.listId))])
          ..where(boardLists.boardId.equals(boardId))
          ..orderBy([
            OrderingTerm(expression: cards.position),
            OrderingTerm(expression: cards.id),
          ]);
    return query.map((row) => row.readTable(cards)).get();
  }

  /// Inserts [entry] into `cards`.
  Future<void> insertCard(CardsCompanion entry) async {
    await into(cards).insert(entry);
  }

  /// Sets `position` of card [cardId]. Used when appending renumbers.
  Future<void> updateCardPosition({
    required String cardId,
    required double position,
  }) async {
    await (update(cards)..where((row) => row.id.equals(cardId))).write(
      CardsCompanion(position: Value(position)),
    );
  }

  /// Board, columns, and cards for [ownerId] and [boardId].
  ///
  /// Emits `null` when that owner has no such board, including after the
  /// open board is deleted. A change to `boards`, `board_lists`, or `cards`
  /// reads all three again in one transaction. `SELECT 1` only wakes the
  /// stream; it is not the snapshot.
  Stream<KanbanBoardSnapshot?> watchBoardSnapshot({
    required String ownerId,
    required String boardId,
  }) {
    return customSelect(
      'SELECT 1',
      readsFrom: {boards, boardLists, cards},
    ).watch().asyncMap((_) {
      return transaction(
        () => _readBoardSnapshot(ownerId: ownerId, boardId: boardId),
      );
    });
  }

  Future<KanbanBoardSnapshot?> _readBoardSnapshot({
    required String ownerId,
    required String boardId,
  }) async {
    final board = await findBoardForOwner(ownerId: ownerId, boardId: boardId);
    if (board == null) {
      return null;
    }

    return KanbanBoardSnapshot(
      board: board,
      lists: await findListsByBoard(boardId),
      cards: await findCardsByBoard(boardId),
    );
  }
}
