import 'dart:async';

import 'package:desks/core/database/app_database.dart' as db;
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/logging/app_logger.dart';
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
import 'package:desks/features/kanban/domain/position_calculator.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/infrastructure/kanban_dao.dart';
import 'package:desks/features/kanban/infrastructure/kanban_mappers.dart';
import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';

/// SQLite boards, columns, and cards.
///
/// Every [IKanbanRepository] method is implemented. [reorderLists] and
/// [moveCard] read neighbors, renumber when the gap is below `0.001`,
/// and write the new position inside one SQLite transaction.
final class SqliteKanbanRepository implements IKanbanRepository {
  /// [clock] supplies the UTC instant stored as `created_at` milliseconds.
  /// Tests pass a fixed clock. The default is [DateTime.now], then converted
  /// to UTC. [positionCalculator] places new columns and cards.
  new({
    required this._kanbanDao,
    PositionCalculator? positionCalculator,
    DateTime Function()? clock,
    AppLogger? logger,
  }) : _positions = positionCalculator ?? const PositionCalculator(),
       _clock = clock ?? DateTime.now,
       _logger = logger ?? const AppLogger.noop();

  final KanbanDao _kanbanDao;
  final PositionCalculator _positions;
  final DateTime Function() _clock;
  final AppLogger _logger;

  @override
  Stream<Either<KanbanFailure, List<Board>>> watchBoards(UniqueId ownerId) {
    return _guardStream(
      _kanbanDao
          .watchBoardsByOwner(ownerId.getOrCrash())
          .map(
            (rows) => Right<KanbanFailure, List<Board>>([
              for (final row in rows) toDomainBoard(row),
            ]),
          ),
    );
  }

  @override
  Future<Either<KanbanFailure, List<BoardWithLists>>> listBoardsWithLists(
    UniqueId ownerId,
  ) {
    return _guard(() {
      return _kanbanDao
          .transaction<Either<KanbanFailure, List<BoardWithLists>>>(() async {
            final owner = ownerId.getOrCrash();
            final boardRows = await _kanbanDao.findBoardsByOwner(owner);
            final listRows = await _kanbanDao.findListsByOwner(owner);
            final listsByBoardId = <String, List<BoardList>>{};
            for (final row in listRows) {
              listsByBoardId
                  .putIfAbsent(row.boardId, () => <BoardList>[])
                  .add(toDomainBoardList(row));
            }
            return Right([
              for (final row in boardRows)
                BoardWithLists(
                  board: toDomainBoard(row),
                  lists: listsByBoardId[row.id] ?? const <BoardList>[],
                ),
            ]);
          });
    });
  }

  @override
  Stream<Either<KanbanFailure, TodayBoard>> watchTodayBoard(UniqueId ownerId) {
    return _guardStream(
      _kanbanDao
          .watchTodaySnapshot(
            ownerId.getOrCrash(),
            matchesListTitle: TodayBoardRules.isInProgressListTitle,
          )
          .map(
            (snapshot) => Right<KanbanFailure, TodayBoard>(_toToday(snapshot)),
          ),
    );
  }

  @override
  Future<Either<KanbanFailure, Board>> createBoard({
    required UniqueId ownerId,
    required BoardTitle title,
    required BoardColor color,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Board>>(() async {
        final existing = await _kanbanDao.findBoardsByOwner(
          ownerId.getOrCrash(),
        );
        final placement = _positions.prependPosition([
          for (final row in existing) Position.fromTrustedDouble(row.position),
        ]);
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in existing.indexed) {
            await _kanbanDao.updateBoardPosition(
              boardId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        final id = UniqueId();
        final createdAt = _nowUtc();
        final position = placement.targetPosition;
        await _kanbanDao.insertBoard(
          db.BoardsCompanion.insert(
            id: id.getOrCrash(),
            ownerId: ownerId.getOrCrash(),
            title: title.getOrCrash(),
            colorHex: color.getOrCrash(),
            position: Value(position.getOrCrash()),
            createdAt: createdAt.millisecondsSinceEpoch,
          ),
        );
        return Right(
          Board(
            id: id,
            ownerId: ownerId,
            title: title,
            color: color,
            position: position,
            createdAt: createdAt,
          ),
        );
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> reorderBoards({
    required UniqueId ownerId,
    required UniqueId boardId,
    required int targetIndex,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final rows = await _kanbanDao.findBoardsByOwner(ownerId.getOrCrash());
        final sourceIndex = rows.indexWhere(
          (row) => row.id == boardId.getOrCrash(),
        );
        if (sourceIndex < 0) {
          return const Left(KanbanFailure.boardNotFound());
        }
        // Same index in the full list is a no-op: no UPDATE and no renumber.
        if (targetIndex == sourceIndex) {
          return const Right(unit);
        }

        final neighbors = [
          for (final (index, row) in rows.indexed)
            if (index != sourceIndex) row,
        ];
        final placement = _positions.calculate(
          neighborPositions: [
            for (final row in neighbors)
              Position.fromTrustedDouble(row.position),
          ],
          targetIndex: targetIndex,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in neighbors.indexed) {
            await _kanbanDao.updateBoardPosition(
              boardId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        await _kanbanDao.updateBoardPosition(
          boardId: boardId.getOrCrash(),
          position: placement.targetPosition.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> renameBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required BoardTitle title,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        await _kanbanDao.updateBoardTitle(
          boardId: boardId.getOrCrash(),
          title: title.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> updateBoardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required BoardColor color,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        await _kanbanDao.updateBoardColor(
          boardId: boardId.getOrCrash(),
          colorHex: color.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> deleteBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        await _kanbanDao.deleteBoard(boardId.getOrCrash());
        return const Right(unit);
      });
    });
  }

  @override
  Stream<Either<KanbanFailure, BoardDetail>> watchBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
  }) {
    return _guardStream(
      _kanbanDao
          .watchBoardSnapshot(
            ownerId: ownerId.getOrCrash(),
            boardId: boardId.getOrCrash(),
          )
          .map((snapshot) {
            if (snapshot == null) {
              return const Left<KanbanFailure, BoardDetail>(
                KanbanFailure.boardNotFound(),
              );
            }
            return Right(_toDetail(snapshot));
          }),
    );
  }

  @override
  Future<Either<KanbanFailure, BoardList>> createList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required ListTitle title,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, BoardList>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final existing = await _kanbanDao.findListsByBoard(
          boardId.getOrCrash(),
        );
        final placement = _positions.appendPosition([
          for (final row in existing) Position.fromTrustedDouble(row.position),
        ]);
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in existing.indexed) {
            await _kanbanDao.updateListPosition(
              listId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        final id = UniqueId();
        final position = placement.targetPosition;
        await _kanbanDao.insertList(
          db.BoardListsCompanion.insert(
            id: id.getOrCrash(),
            boardId: boardId.getOrCrash(),
            title: title.getOrCrash(),
            position: position.getOrCrash(),
          ),
        );
        return Right(
          BoardList(id: id, boardId: boardId, title: title, position: position),
        );
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> renameList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required ListTitle title,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final list = await _kanbanDao.findListOnBoard(
          boardId: boardId.getOrCrash(),
          listId: listId.getOrCrash(),
        );
        if (list == null) {
          return const Left(KanbanFailure.listNotFound());
        }

        await _kanbanDao.updateListTitle(
          listId: listId.getOrCrash(),
          title: title.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> updateListColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required BoardColor? color,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final list = await _kanbanDao.findListOnBoard(
          boardId: boardId.getOrCrash(),
          listId: listId.getOrCrash(),
        );
        if (list == null) {
          return const Left(KanbanFailure.listNotFound());
        }

        await _kanbanDao.updateListColor(
          listId: listId.getOrCrash(),
          colorHex: color?.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> deleteList({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final list = await _kanbanDao.findListOnBoard(
          boardId: boardId.getOrCrash(),
          listId: listId.getOrCrash(),
        );
        if (list == null) {
          return const Left(KanbanFailure.listNotFound());
        }

        await _kanbanDao.deleteList(listId.getOrCrash());
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> reorderLists({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required int targetIndex,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final rows = await _kanbanDao.findListsByBoard(boardId.getOrCrash());
        final sourceIndex = rows.indexWhere(
          (row) => row.id == listId.getOrCrash(),
        );
        if (sourceIndex < 0) {
          return const Left(KanbanFailure.listNotFound());
        }
        // Same index in the full row is a no-op: no UPDATE and no renumber.
        if (targetIndex == sourceIndex) {
          return const Right(unit);
        }

        final neighbors = [
          for (final (index, row) in rows.indexed)
            if (index != sourceIndex) row,
        ];
        final placement = _positions.calculate(
          neighborPositions: [
            for (final row in neighbors)
              Position.fromTrustedDouble(row.position),
          ],
          targetIndex: targetIndex,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in neighbors.indexed) {
            await _kanbanDao.updateListPosition(
              listId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        await _kanbanDao.updateListPosition(
          listId: listId.getOrCrash(),
          position: placement.targetPosition.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, KanbanCard>> createCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId listId,
    required CardTitle title,
    required CardDescription description,
    List<ChecklistItemDraft> checklistItems = const <ChecklistItemDraft>[],
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, KanbanCard>>(
        () async {
          final owned = await _kanbanDao.findBoardForOwner(
            ownerId: ownerId.getOrCrash(),
            boardId: boardId.getOrCrash(),
          );
          if (owned == null) {
            return const Left(KanbanFailure.boardNotFound());
          }

          final list = await _kanbanDao.findListOnBoard(
            boardId: boardId.getOrCrash(),
            listId: listId.getOrCrash(),
          );
          if (list == null) {
            return const Left(KanbanFailure.listNotFound());
          }

          final position = await _appendCardSlot(listId.getOrCrash());
          final id = UniqueId();
          final createdAt = _nowUtc();
          await _kanbanDao.insertCard(
            db.CardsCompanion.insert(
              id: id.getOrCrash(),
              listId: listId.getOrCrash(),
              title: title.getOrCrash(),
              description: Value(description.getOrCrash()),
              position: position.getOrCrash(),
              createdAt: createdAt.millisecondsSinceEpoch,
            ),
          );
          final createdChecklist = <ChecklistItem>[];
          for (final (index, draft) in checklistItems.indexed) {
            final itemId = UniqueId();
            final itemPosition = Position.fromTrustedDouble(
              PositionCalculator.step * (index + 1),
            );
            await _kanbanDao.insertChecklistItem(
              db.CardChecklistItemsCompanion.insert(
                id: itemId.getOrCrash(),
                cardId: id.getOrCrash(),
                title: draft.title.getOrCrash(),
                isCompleted: Value(draft.isCompleted),
                position: itemPosition.getOrCrash(),
              ),
            );
            createdChecklist.add(
              ChecklistItem(
                id: itemId,
                cardId: id,
                title: draft.title,
                isCompleted: draft.isCompleted,
                position: itemPosition,
              ),
            );
          }
          return Right(
            KanbanCard(
              id: id,
              listId: listId,
              title: title,
              description: description,
              position: position,
              createdAt: createdAt,
              checklistItems: createdChecklist,
            ),
          );
        },
      );
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> updateCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required CardTitle title,
    required CardDescription description,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final card = await _kanbanDao.findCardOnBoard(
          boardId: boardId.getOrCrash(),
          cardId: cardId.getOrCrash(),
        );
        if (card == null) {
          return const Left(KanbanFailure.cardNotFound());
        }

        await _kanbanDao.updateCardTitleAndDescription(
          cardId: cardId.getOrCrash(),
          title: title.getOrCrash(),
          description: description.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> updateCardColor({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required BoardColor? color,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final card = await _kanbanDao.findCardOnBoard(
          boardId: boardId.getOrCrash(),
          cardId: cardId.getOrCrash(),
        );
        if (card == null) {
          return const Left(KanbanFailure.cardNotFound());
        }

        await _kanbanDao.updateCardColor(
          cardId: cardId.getOrCrash(),
          colorHex: color?.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> deleteCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final card = await _kanbanDao.findCardOnBoard(
          boardId: boardId.getOrCrash(),
          cardId: cardId.getOrCrash(),
        );
        if (card == null) {
          return const Left(KanbanFailure.cardNotFound());
        }

        await _kanbanDao.deleteCard(cardId.getOrCrash());
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> moveCard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId targetListId,
    required int targetIndex,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final owned = await _kanbanDao.findBoardForOwner(
          ownerId: ownerId.getOrCrash(),
          boardId: boardId.getOrCrash(),
        );
        if (owned == null) {
          return const Left(KanbanFailure.boardNotFound());
        }

        final targetList = await _kanbanDao.findListOnBoard(
          boardId: boardId.getOrCrash(),
          listId: targetListId.getOrCrash(),
        );
        if (targetList == null) {
          return const Left(KanbanFailure.listNotFound());
        }

        final card = await _kanbanDao.findCardOnBoard(
          boardId: boardId.getOrCrash(),
          cardId: cardId.getOrCrash(),
        );
        if (card == null) {
          return const Left(KanbanFailure.cardNotFound());
        }

        final rows = await _kanbanDao.findCardsByList(
          targetListId.getOrCrash(),
        );
        final List<db.Card> neighbors;
        if (card.listId == targetListId.getOrCrash()) {
          final sourceIndex = rows.indexWhere(
            (row) => row.id == cardId.getOrCrash(),
          );
          if (sourceIndex < 0) {
            return const Left(KanbanFailure.cardNotFound());
          }
          // Same index in this column is a no-op: no UPDATE and no renumber.
          if (targetIndex == sourceIndex) {
            return const Right(unit);
          }
          neighbors = [
            for (final (index, row) in rows.indexed)
              if (index != sourceIndex) row,
          ];
        } else {
          neighbors = rows;
        }

        final placement = _positions.calculate(
          neighborPositions: [
            for (final row in neighbors)
              Position.fromTrustedDouble(row.position),
          ],
          targetIndex: targetIndex,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in neighbors.indexed) {
            await _kanbanDao.updateCardPosition(
              cardId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        await _kanbanDao.updateCardPlacement(
          cardId: cardId.getOrCrash(),
          listId: targetListId.getOrCrash(),
          position: placement.targetPosition.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> moveCardToBoard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final resolved = await _resolveCardTransfer(
          ownerId: ownerId,
          sourceBoardId: sourceBoardId,
          cardId: cardId,
          targetBoardId: targetBoardId,
          targetListId: targetListId,
        );
        switch (resolved) {
          case Left(:final value):
            return Left(value);
          case Right(:final value):
            if (value.listId == targetListId.getOrCrash()) {
              return const Right(unit);
            }
            final position = await _appendCardSlot(targetListId.getOrCrash());
            await _kanbanDao.updateCardPlacement(
              cardId: cardId.getOrCrash(),
              listId: targetListId.getOrCrash(),
              position: position.getOrCrash(),
            );
            return const Right(unit);
        }
      });
    });
  }

  @override
  Future<Either<KanbanFailure, KanbanCard>> copyCard({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, KanbanCard>>(
        () async {
          final resolved = await _resolveCardTransfer(
            ownerId: ownerId,
            sourceBoardId: sourceBoardId,
            cardId: cardId,
            targetBoardId: targetBoardId,
            targetListId: targetListId,
          );
          switch (resolved) {
            case Left(:final value):
              return Left(value);
            case Right(:final value):
              final position = await _appendCardSlot(targetListId.getOrCrash());
              final newId = UniqueId();
              final createdAt = _nowUtc();
              await _kanbanDao.insertCard(
                db.CardsCompanion.insert(
                  id: newId.getOrCrash(),
                  listId: targetListId.getOrCrash(),
                  title: value.title,
                  description: Value(value.description),
                  position: position.getOrCrash(),
                  colorHex: Value(value.colorHex),
                  createdAt: createdAt.millisecondsSinceEpoch,
                ),
              );
              final sourceChecklist = await _kanbanDao.findChecklistItemsByCard(
                cardId.getOrCrash(),
              );
              final copiedChecklist = <ChecklistItem>[];
              for (final item in sourceChecklist) {
                final copiedItemId = UniqueId();
                await _kanbanDao.insertChecklistItem(
                  db.CardChecklistItemsCompanion.insert(
                    id: copiedItemId.getOrCrash(),
                    cardId: newId.getOrCrash(),
                    title: item.title,
                    isCompleted: Value(item.isCompleted),
                    position: item.position,
                  ),
                );
                copiedChecklist.add(
                  ChecklistItem(
                    id: copiedItemId,
                    cardId: newId,
                    title: ChecklistItemTitle.fromTrustedString(item.title),
                    isCompleted: item.isCompleted,
                    position: Position.fromTrustedDouble(item.position),
                  ),
                );
              }
              final colorHex = value.colorHex;
              return Right(
                KanbanCard(
                  id: newId,
                  listId: targetListId,
                  title: CardTitle.fromTrustedString(value.title),
                  description: CardDescription.fromTrustedString(
                    value.description,
                  ),
                  position: position,
                  createdAt: createdAt,
                  color: colorHex == null
                      ? null
                      : BoardColor.fromTrustedString(colorHex),
                  checklistItems: copiedChecklist,
                ),
              );
          }
        },
      );
    });
  }

  @override
  Future<Either<KanbanFailure, ChecklistItem>> addChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required ChecklistItemTitle title,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, ChecklistItem>>(
        () async {
          final ownershipFailure = await _verifyCardOnOwnedBoard(
            ownerId: ownerId,
            boardId: boardId,
            cardId: cardId,
          );
          if (ownershipFailure != null) {
            return Left(ownershipFailure);
          }

          final existing = await _kanbanDao.findChecklistItemsByCard(
            cardId.getOrCrash(),
          );
          final placement = _positions.appendPosition([
            for (final row in existing)
              Position.fromTrustedDouble(row.position),
          ]);
          final renumbered = placement.renumberedNeighborPositions;
          if (renumbered != null) {
            for (final (index, row) in existing.indexed) {
              await _kanbanDao.updateChecklistItemPosition(
                itemId: row.id,
                position: renumbered[index].getOrCrash(),
              );
            }
          }

          final id = UniqueId();
          final position = placement.targetPosition;
          await _kanbanDao.insertChecklistItem(
            db.CardChecklistItemsCompanion.insert(
              id: id.getOrCrash(),
              cardId: cardId.getOrCrash(),
              title: title.getOrCrash(),
              position: position.getOrCrash(),
            ),
          );
          return Right(
            ChecklistItem(
              id: id,
              cardId: cardId,
              title: title,
              isCompleted: false,
              position: position,
            ),
          );
        },
      );
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> toggleChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required bool isCompleted,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final ownershipFailure = await _verifyChecklistItemOnOwnedBoard(
          ownerId: ownerId,
          boardId: boardId,
          cardId: cardId,
          itemId: itemId,
        );
        if (ownershipFailure != null) {
          return Left(ownershipFailure);
        }

        await _kanbanDao.updateChecklistItemCompleted(
          itemId: itemId.getOrCrash(),
          isCompleted: isCompleted,
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> updateChecklistItemTitle({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required ChecklistItemTitle title,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final ownershipFailure = await _verifyChecklistItemOnOwnedBoard(
          ownerId: ownerId,
          boardId: boardId,
          cardId: cardId,
          itemId: itemId,
        );
        if (ownershipFailure != null) {
          return Left(ownershipFailure);
        }

        await _kanbanDao.updateChecklistItemTitle(
          itemId: itemId.getOrCrash(),
          title: title.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> deleteChecklistItem({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final ownershipFailure = await _verifyChecklistItemOnOwnedBoard(
          ownerId: ownerId,
          boardId: boardId,
          cardId: cardId,
          itemId: itemId,
        );
        if (ownershipFailure != null) {
          return Left(ownershipFailure);
        }

        await _kanbanDao.deleteChecklistItem(itemId.getOrCrash());
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<KanbanFailure, Unit>> reorderChecklistItems({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
    required int targetIndex,
  }) {
    return _guard(() {
      return _kanbanDao.transaction<Either<KanbanFailure, Unit>>(() async {
        final cardFailure = await _verifyCardOnOwnedBoard(
          ownerId: ownerId,
          boardId: boardId,
          cardId: cardId,
        );
        if (cardFailure != null) {
          return Left(cardFailure);
        }

        final rows = await _kanbanDao.findChecklistItemsByCard(
          cardId.getOrCrash(),
        );
        final sourceIndex = rows.indexWhere(
          (row) => row.id == itemId.getOrCrash(),
        );
        if (sourceIndex < 0) {
          return const Left(KanbanFailure.checklistItemNotFound());
        }
        // Same index in the full list is a no-op: no UPDATE and no renumber.
        if (targetIndex == sourceIndex) {
          return const Right(unit);
        }

        final neighbors = [
          for (final (index, row) in rows.indexed)
            if (index != sourceIndex) row,
        ];
        final placement = _positions.calculate(
          neighborPositions: [
            for (final row in neighbors)
              Position.fromTrustedDouble(row.position),
          ],
          targetIndex: targetIndex,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          for (final (index, row) in neighbors.indexed) {
            await _kanbanDao.updateChecklistItemPosition(
              itemId: row.id,
              position: renumbered[index].getOrCrash(),
            );
          }
        }

        await _kanbanDao.updateChecklistItemPosition(
          itemId: itemId.getOrCrash(),
          position: placement.targetPosition.getOrCrash(),
        );
        return const Right(unit);
      });
    });
  }

  Future<KanbanFailure?> _verifyCardOnOwnedBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
  }) async {
    final owned = await _kanbanDao.findBoardForOwner(
      ownerId: ownerId.getOrCrash(),
      boardId: boardId.getOrCrash(),
    );
    if (owned == null) {
      return const KanbanFailure.boardNotFound();
    }

    final card = await _kanbanDao.findCardOnBoard(
      boardId: boardId.getOrCrash(),
      cardId: cardId.getOrCrash(),
    );
    if (card == null) {
      return const KanbanFailure.cardNotFound();
    }
    return null;
  }

  Future<KanbanFailure?> _verifyChecklistItemOnOwnedBoard({
    required UniqueId ownerId,
    required UniqueId boardId,
    required UniqueId cardId,
    required UniqueId itemId,
  }) async {
    final cardFailure = await _verifyCardOnOwnedBoard(
      ownerId: ownerId,
      boardId: boardId,
      cardId: cardId,
    );
    if (cardFailure != null) {
      return cardFailure;
    }

    final item = await _kanbanDao.findChecklistItemOnCard(
      cardId: cardId.getOrCrash(),
      itemId: itemId.getOrCrash(),
    );
    if (item == null) {
      return const KanbanFailure.checklistItemNotFound();
    }
    return null;
  }

  Future<Either<KanbanFailure, db.Card>> _resolveCardTransfer({
    required UniqueId ownerId,
    required UniqueId sourceBoardId,
    required UniqueId cardId,
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  }) async {
    final owner = ownerId.getOrCrash();
    final sourceBoard = await _kanbanDao.findBoardForOwner(
      ownerId: owner,
      boardId: sourceBoardId.getOrCrash(),
    );
    if (sourceBoard == null) {
      return const Left(KanbanFailure.boardNotFound());
    }

    if (targetBoardId != sourceBoardId) {
      final targetBoard = await _kanbanDao.findBoardForOwner(
        ownerId: owner,
        boardId: targetBoardId.getOrCrash(),
      );
      if (targetBoard == null) {
        return const Left(KanbanFailure.boardNotFound());
      }
    }

    final targetList = await _kanbanDao.findListOnBoard(
      boardId: targetBoardId.getOrCrash(),
      listId: targetListId.getOrCrash(),
    );
    if (targetList == null) {
      return const Left(KanbanFailure.listNotFound());
    }

    final card = await _kanbanDao.findCardOnBoard(
      boardId: sourceBoardId.getOrCrash(),
      cardId: cardId.getOrCrash(),
    );
    if (card == null) {
      return const Left(KanbanFailure.cardNotFound());
    }
    return Right(card);
  }

  Future<Position> _appendCardSlot(String listId) async {
    final existing = await _kanbanDao.findCardsByList(listId);
    final placement = _positions.appendPosition([
      for (final row in existing) Position.fromTrustedDouble(row.position),
    ]);
    final renumbered = placement.renumberedNeighborPositions;
    if (renumbered != null) {
      for (final (index, row) in existing.indexed) {
        await _kanbanDao.updateCardPosition(
          cardId: row.id,
          position: renumbered[index].getOrCrash(),
        );
      }
    }
    return placement.targetPosition;
  }

  Map<String, List<ChecklistItem>> _groupChecklistItemsByCardId(
    List<db.CardChecklistItemRow> rows,
  ) {
    final byCardId = <String, List<ChecklistItem>>{};
    for (final row in rows) {
      byCardId
          .putIfAbsent(row.cardId, () => <ChecklistItem>[])
          .add(toDomainChecklistItem(row));
    }
    return byCardId;
  }

  BoardDetail _toDetail(KanbanBoardSnapshot snapshot) {
    final checklistByCardId = _groupChecklistItemsByCardId(
      snapshot.checklistItems,
    );
    final cardsByListId = <String, List<KanbanCard>>{};
    for (final row in snapshot.cards) {
      cardsByListId
          .putIfAbsent(row.listId, () => <KanbanCard>[])
          .add(
            toDomainKanbanCard(
              row,
              checklistItems:
                  checklistByCardId[row.id] ?? const <ChecklistItem>[],
            ),
          );
    }

    return BoardDetail(
      board: toDomainBoard(snapshot.board),
      lists: [
        for (final row in snapshot.lists)
          BoardListWithCards(
            list: toDomainBoardList(row),
            cards: cardsByListId[row.id] ?? const <KanbanCard>[],
          ),
      ],
    );
  }

  TodayBoard _toToday(KanbanTodaySnapshot snapshot) {
    final inProgressListIdsByBoard = <String, List<String>>{};
    for (final list in snapshot.lists) {
      if (TodayBoardRules.isInProgressListTitle(list.title)) {
        inProgressListIdsByBoard
            .putIfAbsent(list.boardId, () => <String>[])
            .add(list.id);
      }
    }
    if (inProgressListIdsByBoard.isEmpty) {
      return const TodayBoard(columns: <TodayBoardColumn>[]);
    }

    final checklistByCardId = _groupChecklistItemsByCardId(
      snapshot.checklistItems,
    );
    final activeListIds = <String>{
      for (final ids in inProgressListIdsByBoard.values) ...ids,
    };
    final cardsByListId = <String, List<KanbanCard>>{};
    for (final card in snapshot.cards) {
      if (activeListIds.contains(card.listId)) {
        cardsByListId
            .putIfAbsent(card.listId, () => <KanbanCard>[])
            .add(
              toDomainKanbanCard(
                card,
                checklistItems:
                    checklistByCardId[card.id] ?? const <ChecklistItem>[],
              ),
            );
      }
    }

    final columns = <TodayBoardColumn>[];
    for (final boardRow in snapshot.boards) {
      final matchingListIds = inProgressListIdsByBoard[boardRow.id];
      if (matchingListIds == null) {
        continue;
      }
      final cards = <KanbanCard>[
        for (final listId in matchingListIds) ...?cardsByListId[listId],
      ];
      if (cards.isEmpty) {
        continue;
      }
      columns.add(
        TodayBoardColumn(board: toDomainBoard(boardRow), cards: cards),
      );
    }
    return TodayBoard(columns: columns);
  }

  DateTime _nowUtc() {
    return DateTime.fromMillisecondsSinceEpoch(
      _clock().toUtc().millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  Future<Either<KanbanFailure, T>> _guard<T>(
    Future<Either<KanbanFailure, T>> Function() action,
  ) async {
    try {
      return await action();
    } on Object catch (error, stackTrace) {
      _logger.error('Kanban repository operation failed', error, stackTrace);
      return Left<KanbanFailure, T>(const KanbanFailure.databaseFailure());
    }
  }

  Stream<Either<KanbanFailure, T>> _guardStream<T>(
    Stream<Either<KanbanFailure, T>> source,
  ) {
    return source.transform(
      StreamTransformer<
        Either<KanbanFailure, T>,
        Either<KanbanFailure, T>
      >.fromHandlers(
        handleError: (error, stackTrace, sink) {
          _logger.error('Kanban repository stream failed', error, stackTrace);
          sink.add(
            Left<KanbanFailure, T>(const KanbanFailure.databaseFailure()),
          );
        },
      ),
    );
  }
}
