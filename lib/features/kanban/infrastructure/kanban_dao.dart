import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/tables.dart';
import 'package:drift/drift.dart';

part 'kanban_dao.g.dart';

/// One consistent read of a board, its columns, cards, and checklist items.
///
/// [lists] are `position ASC, id ASC`. [cards] are `position ASC, id ASC`
/// across the board; callers group them by [Card.listId]. [checklistItems]
/// are `position ASC, id ASC`; callers group them by
/// [CardChecklistItemRow.cardId].
final class KanbanBoardSnapshot {
  /// [board] is the owned row. [lists], [cards], and [checklistItems] belong
  /// to it.
  const new({
    required this.board,
    required this.lists,
    required this.cards,
    this.checklistItems = const <CardChecklistItemRow>[],
  });

  /// Owned board row.
  final Board board;

  /// Columns of [board], `position ASC, id ASC`.
  final List<BoardList> lists;

  /// Cards on those columns, `position ASC, id ASC`.
  final List<Card> cards;

  /// Checklist items on those cards, `position ASC, id ASC`.
  final List<CardChecklistItemRow> checklistItems;
}

/// Consistent read of all boards, columns, cards, and checklist items owned by
/// a user for the virtual «Сегодня» board projection.
final class KanbanTodaySnapshot {
  /// [boards], [lists], [cards], and [checklistItems] are in canonical
  /// `position ASC, id ASC`.
  const new({
    required this.boards,
    required this.lists,
    required this.cards,
    this.checklistItems = const <CardChecklistItemRow>[],
  });

  /// Empty snapshot when the owner has no boards or columns.
  static const empty = KanbanTodaySnapshot(
    boards: <Board>[],
    lists: <BoardList>[],
    cards: <Card>[],
  );

  /// All boards of the owner, `position ASC, id ASC`.
  final List<Board> boards;

  /// All columns of the owner's boards, `position ASC, id ASC`.
  final List<BoardList> lists;

  /// All cards on the owner's boards, `position ASC, id ASC`.
  final List<Card> cards;

  /// Checklist items for [cards], `position ASC, id ASC`.
  final List<CardChecklistItemRow> checklistItems;
}

/// Reads and writes `boards`, `board_lists`, `cards`, and
/// `card_checklist_items`.
@DriftAccessor(tables: [Boards, BoardLists, Cards, CardChecklistItems])
class KanbanDao extends DatabaseAccessor<AppDatabase> with _$KanbanDaoMixin {
  /// [attachedDatabase] is the open application database.
  new(super.attachedDatabase);

  /// Boards of [ownerId], `position ASC, id ASC`.
  Stream<List<Board>> watchBoardsByOwner(String ownerId) {
    final query = select(boards)
      ..where((row) => row.ownerId.equals(ownerId))
      ..orderBy([
        (row) => OrderingTerm(expression: row.position),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.watch();
  }

  /// Boards of [ownerId], `position ASC, id ASC`.
  Future<List<Board>> findBoardsByOwner(String ownerId) {
    final query = select(boards)
      ..where((row) => row.ownerId.equals(ownerId))
      ..orderBy([
        (row) => OrderingTerm(expression: row.position),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.get();
  }

  /// Sets `position` of board [boardId].
  Future<void> updateBoardPosition({
    required String boardId,
    required double position,
  }) async {
    await (update(boards)..where((row) => row.id.equals(boardId))).write(
      BoardsCompanion(position: Value(position)),
    );
  }

  /// All columns on boards owned by [ownerId], `position ASC, id ASC`.
  Future<List<BoardList>> findListsByOwner(String ownerId) {
    final query =
        select(boardLists)
            .join([innerJoin(boards, boards.id.equalsExp(boardLists.boardId))])
          ..where(boards.ownerId.equals(ownerId))
          ..orderBy([
            OrderingTerm(expression: boardLists.position),
            OrderingTerm(expression: boardLists.id),
          ]);
    return query.map((row) => row.readTable(boardLists)).get();
  }

  /// Inserts [entry] into `boards`.
  Future<void> insertBoard(BoardsCompanion entry) async {
    await into(boards).insert(entry);
  }

  /// Sets `title` of board [boardId]. Other columns stay unchanged.
  Future<void> updateBoardTitle({
    required String boardId,
    required String title,
  }) async {
    await (update(boards)..where((row) => row.id.equals(boardId))).write(
      BoardsCompanion(title: Value(title)),
    );
  }

  /// Sets `color_hex` of board [boardId]. Other columns stay unchanged.
  Future<void> updateBoardColor({
    required String boardId,
    required String colorHex,
  }) async {
    await (update(boards)..where((row) => row.id.equals(boardId))).write(
      BoardsCompanion(colorHex: Value(colorHex)),
    );
  }

  /// Deletes board [boardId]. Columns and cards cascade.
  Future<void> deleteBoard(String boardId) async {
    await (delete(boards)..where((row) => row.id.equals(boardId))).go();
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

  /// Sets `title` of column [listId]. Other columns stay unchanged.
  Future<void> updateListTitle({
    required String listId,
    required String title,
  }) async {
    await (update(boardLists)..where((row) => row.id.equals(listId))).write(
      BoardListsCompanion(title: Value(title)),
    );
  }

  /// Sets `color_hex` of column [listId] (`null` clears the color).
  Future<void> updateListColor({
    required String listId,
    required String? colorHex,
  }) async {
    await (update(boardLists)..where((row) => row.id.equals(listId))).write(
      BoardListsCompanion(colorHex: Value(colorHex)),
    );
  }

  /// Deletes column [listId]. Its cards cascade.
  Future<void> deleteList(String listId) async {
    await (delete(boardLists)..where((row) => row.id.equals(listId))).go();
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

  /// Cards belonging to any column in [listIds], `position ASC, id ASC`.
  ///
  /// Queries in chunks of 500 to stay comfortably under SQLite's bind-parameter
  /// limit (`SQLITE_MAX_VARIABLE_NUMBER`).
  Future<List<Card>> findCardsByListIds(List<String> listIds) async {
    if (listIds.isEmpty) {
      return const <Card>[];
    }
    const chunkSize = 500;
    final result = <Card>[];
    for (var start = 0; start < listIds.length; start += chunkSize) {
      final end = (start + chunkSize).clamp(0, listIds.length);
      final chunk = listIds.sublist(start, end);
      final query = select(cards)
        ..where((row) => row.listId.isIn(chunk))
        ..orderBy([
          (row) => OrderingTerm(expression: row.position),
          (row) => OrderingTerm(expression: row.id),
        ]);
      result.addAll(await query.get());
    }
    return result;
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

  /// Sets `list_id` and `position` of card [cardId].
  ///
  /// `title`, `description`, and `created_at` stay unchanged.
  Future<void> updateCardPlacement({
    required String cardId,
    required String listId,
    required double position,
  }) async {
    await (update(cards)..where((row) => row.id.equals(cardId))).write(
      CardsCompanion(listId: Value(listId), position: Value(position)),
    );
  }

  /// Card [cardId] whose column belongs to [boardId], if that row exists.
  ///
  /// Joins `cards` to `board_lists`, so a card from another board does not
  /// match.
  Future<Card?> findCardOnBoard({
    required String boardId,
    required String cardId,
  }) {
    final query = select(cards).join([
      innerJoin(boardLists, boardLists.id.equalsExp(cards.listId)),
    ])..where(cards.id.equals(cardId) & boardLists.boardId.equals(boardId));
    return query.map((row) => row.readTable(cards)).getSingleOrNull();
  }

  /// Sets `title` and `description` of card [cardId].
  ///
  /// `list_id`, `position`, `color_hex`, and `created_at` stay unchanged.
  Future<void> updateCardTitleAndDescription({
    required String cardId,
    required String title,
    required String description,
  }) async {
    await (update(cards)..where((row) => row.id.equals(cardId))).write(
      CardsCompanion(title: Value(title), description: Value(description)),
    );
  }

  /// Sets `color_hex` of card [cardId] (`null` clears the color).
  Future<void> updateCardColor({
    required String cardId,
    required String? colorHex,
  }) async {
    await (update(cards)..where((row) => row.id.equals(cardId))).write(
      CardsCompanion(colorHex: Value(colorHex)),
    );
  }

  /// Deletes card [cardId]. Neighbor positions are not recalculated.
  Future<void> deleteCard(String cardId) async {
    await (delete(cards)..where((row) => row.id.equals(cardId))).go();
  }

  /// Checklist items of [cardId], `position ASC, id ASC`.
  Future<List<CardChecklistItemRow>> findChecklistItemsByCard(String cardId) {
    final query = select(cardChecklistItems)
      ..where((row) => row.cardId.equals(cardId))
      ..orderBy([
        (row) => OrderingTerm(expression: row.position),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.get();
  }

  /// Checklist items on [boardId], joined through `cards` and `board_lists`.
  ///
  /// Order is `card_checklist_items.position ASC,
  /// card_checklist_items.id ASC`.
  Future<List<CardChecklistItemRow>> findChecklistItemsByBoard(String boardId) {
    final query =
        select(cardChecklistItems).join([
            innerJoin(cards, cards.id.equalsExp(cardChecklistItems.cardId)),
            innerJoin(boardLists, boardLists.id.equalsExp(cards.listId)),
          ])
          ..where(boardLists.boardId.equals(boardId))
          ..orderBy([
            OrderingTerm(expression: cardChecklistItems.position),
            OrderingTerm(expression: cardChecklistItems.id),
          ]);
    return query.map((row) => row.readTable(cardChecklistItems)).get();
  }

  /// Checklist items belonging to any card in [cardIds],
  /// ordered `position ASC, id ASC`.
  ///
  /// Queries in chunks of 500 to stay comfortably under SQLite's bind-parameter
  /// limit (`SQLITE_MAX_VARIABLE_NUMBER`).
  Future<List<CardChecklistItemRow>> findChecklistItemsByCardIds(
    List<String> cardIds,
  ) async {
    if (cardIds.isEmpty) {
      return const <CardChecklistItemRow>[];
    }
    const chunkSize = 500;
    final result = <CardChecklistItemRow>[];
    for (var start = 0; start < cardIds.length; start += chunkSize) {
      final end = (start + chunkSize).clamp(0, cardIds.length);
      final chunk = cardIds.sublist(start, end);
      final query = select(cardChecklistItems)
        ..where((row) => row.cardId.isIn(chunk))
        ..orderBy([
          (row) => OrderingTerm(expression: row.position),
          (row) => OrderingTerm(expression: row.id),
        ]);
      result.addAll(await query.get());
    }
    return result;
  }

  /// Checklist item [itemId] on [cardId], if that row exists.
  Future<CardChecklistItemRow?> findChecklistItemOnCard({
    required String cardId,
    required String itemId,
  }) {
    final query = select(cardChecklistItems)
      ..where((row) => row.id.equals(itemId) & row.cardId.equals(cardId));
    return query.getSingleOrNull();
  }

  /// Inserts [entry] into `card_checklist_items`.
  Future<void> insertChecklistItem(CardChecklistItemsCompanion entry) async {
    await into(cardChecklistItems).insert(entry);
  }

  /// Sets `position` of checklist item [itemId].
  Future<void> updateChecklistItemPosition({
    required String itemId,
    required double position,
  }) async {
    await (update(cardChecklistItems)..where((row) => row.id.equals(itemId)))
        .write(CardChecklistItemsCompanion(position: Value(position)));
  }

  /// Sets `is_completed` of checklist item [itemId].
  Future<void> updateChecklistItemCompleted({
    required String itemId,
    required bool isCompleted,
  }) async {
    await (update(cardChecklistItems)..where((row) => row.id.equals(itemId)))
        .write(CardChecklistItemsCompanion(isCompleted: Value(isCompleted)));
  }

  /// Sets `title` of checklist item [itemId].
  Future<void> updateChecklistItemTitle({
    required String itemId,
    required String title,
  }) async {
    await (update(cardChecklistItems)..where((row) => row.id.equals(itemId)))
        .write(CardChecklistItemsCompanion(title: Value(title)));
  }

  /// Deletes checklist item [itemId]. Neighbor positions are not recalculated.
  Future<void> deleteChecklistItem(String itemId) async {
    await (delete(
      cardChecklistItems,
    )..where((row) => row.id.equals(itemId))).go();
  }

  /// Board, columns, cards, and checklist items for [ownerId] and [boardId].
  ///
  /// Emits `null` when that owner has no such board, including after the
  /// open board is deleted. A change to `boards`, `board_lists`, `cards`, or
  /// `card_checklist_items` reads all four again in one transaction.
  /// `SELECT 1` only wakes the stream; it is not the snapshot.
  Stream<KanbanBoardSnapshot?> watchBoardSnapshot({
    required String ownerId,
    required String boardId,
  }) {
    return customSelect(
      'SELECT 1',
      readsFrom: {boards, boardLists, cards, cardChecklistItems},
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
      checklistItems: await findChecklistItemsByBoard(boardId),
    );
  }

  /// Reactive snapshot of boards, matching columns, their cards, and checklist
  /// items for [ownerId].
  ///
  /// Only cards belonging to lists accepted by [matchesListTitle] (and their
  /// checklist items) are queried, avoiding loading unrelated rows across all
  /// user boards.
  Stream<KanbanTodaySnapshot> watchTodaySnapshot(
    String ownerId, {
    required bool Function(String title) matchesListTitle,
  }) {
    return customSelect(
      'SELECT 1',
      readsFrom: {boards, boardLists, cards, cardChecklistItems},
    ).watch().asyncMap((_) {
      return transaction(
        () => _readTodaySnapshot(ownerId, matchesListTitle: matchesListTitle),
      );
    });
  }

  Future<KanbanTodaySnapshot> _readTodaySnapshot(
    String ownerId, {
    required bool Function(String title) matchesListTitle,
  }) async {
    final ownerBoards = await findBoardsByOwner(ownerId);
    if (ownerBoards.isEmpty) {
      return KanbanTodaySnapshot.empty;
    }
    final ownerLists = await findListsByOwner(ownerId);
    final activeLists = [
      for (final list in ownerLists)
        if (matchesListTitle(list.title)) list,
    ];
    if (activeLists.isEmpty) {
      return KanbanTodaySnapshot.empty;
    }
    final activeCards = await findCardsByListIds([
      for (final list in activeLists) list.id,
    ]);
    final checklistItems = await findChecklistItemsByCardIds([
      for (final card in activeCards) card.id,
    ]);
    return KanbanTodaySnapshot(
      boards: ownerBoards,
      lists: activeLists,
      cards: activeCards,
      checklistItems: checklistItems,
    );
  }
}
