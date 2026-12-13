import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

/// Open board snapshot and DnD ordering coordinator for `/boards/:boardId`.
///
/// [BoardDetailStarted] stays on the default concurrent transformer so
/// `emit.forEach` does not block ordering events. Column reorders and card
/// moves share [BoardDetailOrderActionRequested] and `sequential()`, so each
/// calculation sees the board left by the previous one.
final class BoardDetailBloc extends Bloc<BoardDetailEvent, BoardDetailState> {
  /// Uses [BoardDetailService] for board snapshot and ordering operations.
  new(this._service) : super(const BoardDetailState()) {
    on<BoardDetailStarted>(_onStarted);
    on<BoardDetailOrderActionRequested>(
      _onOrderAction,
      transformer: sequential(),
    );
    on<BoardDetailMoveFailureCleared>(_onMoveFailureCleared);
    on<BoardDetailBoardDeletedMarked>(_onBoardDeletedMarked);
  }

  final BoardDetailService _service;
  UniqueId? _ownerId;
  UniqueId? _boardId;
  var _watching = false;
  var _orderDepth = 0;

  /// Board snapshot that arrived while an order action was still awaiting
  /// SQLite. On success it is applied when its topology matches the optimistic
  /// board or differs from the pre-drag board (so concurrent non-order
  /// mutations are not dropped, while a stale pre-drag snapshot is ignored).
  /// On failure it replaces the stale pre-drag rollback snapshot so concurrent
  /// mutations survive.
  BoardDetail? _watchedDuringOrder;

  Future<void> _onStarted(
    BoardDetailStarted event,
    Emitter<BoardDetailState> emit,
  ) {
    if (_watching) {
      return Future<void>.value();
    }
    _watching = true;
    _ownerId = event.ownerId;
    _boardId = event.boardId;
    return emit.forEach(
      _service.watchBoard(ownerId: event.ownerId, boardId: event.boardId),
      onData: (snapshot) => snapshot.match(
        (failure) => switch (failure) {
          BoardNotFound() => state.copyWith(
            isLoading: false,
            notFound: true,
            loadFailure: failure,
            detail: null,
          ),
          EmptyTitle() ||
          TitleTooLong() ||
          DescriptionTooLong() ||
          InvalidColor() ||
          ListNotFound() ||
          CardNotFound() ||
          EmptyChecklistItemTitle() ||
          ChecklistItemTitleTooLong() ||
          ChecklistItemNotFound() ||
          DatabaseFailure() => state.copyWith(
            isLoading: false,
            notFound: false,
            loadFailure: failure,
          ),
        },
        (detail) {
          if (_orderDepth > 0) {
            _watchedDuringOrder = detail;
            return state.copyWith(
              isLoading: false,
              notFound: false,
              loadFailure: null,
            );
          }
          return state.copyWith(
            isLoading: false,
            notFound: false,
            loadFailure: null,
            detail: detail,
          );
        },
      ),
    );
  }

  void _onMoveFailureCleared(
    BoardDetailMoveFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.moveFailure != null) {
      emit(state.copyWith(moveFailure: null));
    }
  }

  void _onBoardDeletedMarked(
    BoardDetailBoardDeletedMarked event,
    Emitter<BoardDetailState> emit,
  ) {
    if (!state.boardDeleted) {
      emit(state.copyWith(boardDeleted: true));
    }
  }

  Future<void> _onOrderAction(
    BoardDetailOrderActionRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    final ownerId = _ownerId;
    final boardId = _boardId;
    final detail = state.detail;
    if (ownerId == null || boardId == null || detail == null) {
      return;
    }

    switch (event.action) {
      case BoardReorderLists(:final listId, :final targetIndex):
        final sourceIndex = _listIndex(detail, listId);
        if (sourceIndex < 0 || targetIndex == sourceIndex) {
          return;
        }
        await _commitOrder(
          emit: emit,
          previous: detail,
          optimistic: _reorderLists(detail, sourceIndex, targetIndex) ?? detail,
          run: () => _service.reorderLists(
            ownerId: ownerId,
            boardId: boardId,
            listId: listId,
            targetIndex: targetIndex,
          ),
        );
      case BoardMoveCard(
        :final cardId,
        :final targetListId,
        :final targetIndex,
      ):
        final source = _findCard(detail, cardId);
        if (source == null) {
          return;
        }
        if (source.listId == targetListId && targetIndex == source.cardIndex) {
          return;
        }
        await _commitOrder(
          emit: emit,
          previous: detail,
          optimistic:
              _moveCard(detail, source, targetListId, targetIndex) ?? detail,
          run: () => _service.moveCard(
            ownerId: ownerId,
            boardId: boardId,
            cardId: cardId,
            targetListId: targetListId,
            targetIndex: targetIndex,
          ),
        );
    }
  }

  Future<void> _commitOrder({
    required Emitter<BoardDetailState> emit,
    required BoardDetail previous,
    required BoardDetail optimistic,
    required Future<Either<KanbanFailure, Unit>> Function() run,
  }) async {
    _orderDepth++;
    _watchedDuringOrder = null;
    emit(state.copyWith(detail: optimistic, moveFailure: null));
    try {
      final result = await run();
      if (emit.isDone) {
        return;
      }
      final watched = _watchedDuringOrder;
      _watchedDuringOrder = null;
      result.match(
        (failure) => emit(
          state.copyWith(detail: watched ?? previous, moveFailure: failure),
        ),
        (_) {
          if (watched != null &&
              (_sameArrangement(optimistic, watched) ||
                  !_sameArrangement(previous, watched))) {
            emit(state.copyWith(detail: watched));
          }
        },
      );
    } finally {
      _orderDepth--;
    }
  }
}

/// Column ids and card ids in read order. Positions may differ.
bool _sameArrangement(BoardDetail left, BoardDetail right) {
  if (left.lists.length != right.lists.length) {
    return false;
  }
  for (var listIndex = 0; listIndex < left.lists.length; listIndex++) {
    final leftColumn = left.lists[listIndex];
    final rightColumn = right.lists[listIndex];
    if (leftColumn.list.id != rightColumn.list.id) {
      return false;
    }
    if (leftColumn.cards.length != rightColumn.cards.length) {
      return false;
    }
    for (var cardIndex = 0; cardIndex < leftColumn.cards.length; cardIndex++) {
      if (leftColumn.cards[cardIndex].id != rightColumn.cards[cardIndex].id) {
        return false;
      }
    }
  }
  return true;
}

int _listIndex(BoardDetail detail, UniqueId listId) {
  return detail.lists.indexWhere((column) => column.list.id == listId);
}

BoardDetail? _reorderLists(
  BoardDetail detail,
  int sourceIndex,
  int targetIndex,
) {
  final last = detail.lists.length - 1;
  if (targetIndex < 0 || targetIndex > last) {
    return null;
  }
  final lists = [...detail.lists];
  final moved = lists.removeAt(sourceIndex);
  lists.insert(targetIndex, moved);
  return detail.copyWith(lists: lists);
}

final class _CardSpot {
  const new({
    required this.listIndex,
    required this.cardIndex,
    required this.listId,
  });

  final int listIndex;
  final int cardIndex;
  final UniqueId listId;
}

_CardSpot? _findCard(BoardDetail detail, UniqueId cardId) {
  for (var listIndex = 0; listIndex < detail.lists.length; listIndex++) {
    final cards = detail.lists[listIndex].cards;
    for (var cardIndex = 0; cardIndex < cards.length; cardIndex++) {
      if (cards[cardIndex].id == cardId) {
        return _CardSpot(
          listIndex: listIndex,
          cardIndex: cardIndex,
          listId: detail.lists[listIndex].list.id,
        );
      }
    }
  }
  return null;
}

BoardDetail? _moveCard(
  BoardDetail detail,
  _CardSpot source,
  UniqueId targetListId,
  int targetIndex,
) {
  final targetListIndex = _listIndex(detail, targetListId);
  if (targetListIndex < 0) {
    return null;
  }
  final targetLength = detail.lists[targetListIndex].cards.length;
  final maxIndex = source.listIndex == targetListIndex
      ? targetLength - 1
      : targetLength;
  if (targetIndex < 0 || targetIndex > maxIndex) {
    return null;
  }

  final cards = [
    for (final column in detail.lists) [...column.cards],
  ];
  final card = cards[source.listIndex].removeAt(source.cardIndex);
  final moved = card.listId == targetListId
      ? card
      : card.copyWith(listId: targetListId);
  cards[targetListIndex].insert(targetIndex, moved);
  return detail.copyWith(
    lists: [
      for (var index = 0; index < detail.lists.length; index++)
        BoardListWithCards(list: detail.lists[index].list, cards: cards[index]),
    ],
  );
}
