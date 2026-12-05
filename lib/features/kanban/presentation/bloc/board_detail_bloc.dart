import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';

/// Open board for `/boards/:boardId`.
///
/// [BoardDetailStarted] and the dialog events stay on the default concurrent
/// transformer so `emit.forEach` does not block them. Column reorders and
/// card moves share [BoardDetailOrderActionRequested] and `sequential()`, so
/// each calculation sees the board left by the previous one.
final class BoardDetailBloc extends Bloc<BoardDetailEvent, BoardDetailState> {
  /// Uses [BoardDetailService] for columns/cards and [BoardsService] for the
  /// open board's rename and delete actions.
  new(this._service, this._boardsService) : super(const BoardDetailState()) {
    on<BoardDetailStarted>(_onStarted);
    on<BoardDetailCreateListRequested>(_onCreateList);
    on<BoardDetailCreateCardRequested>(_onCreateCard);
    on<BoardDetailListFailureCleared>(_onListFailureCleared);
    on<BoardDetailCardFailureCleared>(_onCardFailureCleared);
    on<BoardDetailRenameBoardRequested>(_onRenameBoard);
    on<BoardDetailBoardRenameFailureCleared>(_onBoardRenameFailureCleared);
    on<BoardDetailDeleteBoardRequested>(_onDeleteBoard);
    on<BoardDetailBoardDeleteFailureCleared>(_onBoardDeleteFailureCleared);
    on<BoardDetailRenameListRequested>(_onRenameList);
    on<BoardDetailListRenameFailureCleared>(_onListRenameFailureCleared);
    on<BoardDetailDeleteListRequested>(_onDeleteList);
    on<BoardDetailListDeleteFailureCleared>(_onListDeleteFailureCleared);
    on<BoardDetailUpdateCardRequested>(_onUpdateCard);
    on<BoardDetailCardUpdateFailureCleared>(_onCardUpdateFailureCleared);
    on<BoardDetailDeleteCardRequested>(_onDeleteCard);
    on<BoardDetailCardDeleteFailureCleared>(_onCardDeleteFailureCleared);
    on<BoardDetailOrderActionRequested>(
      _onOrderAction,
      transformer: sequential(),
    );
  }

  final BoardDetailService _service;
  final BoardsService _boardsService;
  UniqueId? _ownerId;
  UniqueId? _boardId;
  var _watching = false;
  var _listInFlight = false;
  var _cardInFlight = false;
  var _renameBoardInFlight = false;
  var _deleteBoardInFlight = false;
  var _renameListInFlight = false;
  var _deleteListInFlight = false;
  var _updateCardInFlight = false;
  var _deleteCardInFlight = false;
  var _orderDepth = 0;

  /// Board snapshot that arrived while an order action was still awaiting
  /// SQLite. It is applied after a successful write only when its column and
  /// card order matches the optimistic board, so the saved positions replace
  /// the in-memory ones. A snapshot that still has the previous order is
  /// ignored.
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

  Future<void> _onCreateList(
    BoardDetailCreateListRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_listInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _listInFlight = true;
    emit(state.copyWith(isSubmittingList: true, listFailure: null));
    try {
      final result = await _service.createList(
        ownerId: ownerId,
        boardId: boardId,
        title: event.title,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) =>
            emit(state.copyWith(isSubmittingList: false, listFailure: failure)),
        (_) => emit(
          state.copyWith(
            isSubmittingList: false,
            listCreatedNonce: state.listCreatedNonce + 1,
          ),
        ),
      );
    } finally {
      _listInFlight = false;
    }
  }

  Future<void> _onCreateCard(
    BoardDetailCreateCardRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_cardInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _cardInFlight = true;
    emit(state.copyWith(isSubmittingCard: true, cardFailure: null));
    try {
      final result = await _service.createCard(
        ownerId: ownerId,
        boardId: boardId,
        listId: event.listId,
        title: event.title,
        description: event.description,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) =>
            emit(state.copyWith(isSubmittingCard: false, cardFailure: failure)),
        (_) => emit(
          state.copyWith(
            isSubmittingCard: false,
            cardCreatedNonce: state.cardCreatedNonce + 1,
          ),
        ),
      );
    } finally {
      _cardInFlight = false;
    }
  }

  void _onListFailureCleared(
    BoardDetailListFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.listFailure != null) {
      emit(state.copyWith(listFailure: null));
    }
  }

  void _onCardFailureCleared(
    BoardDetailCardFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.cardFailure != null) {
      emit(state.copyWith(cardFailure: null));
    }
  }

  Future<void> _onRenameBoard(
    BoardDetailRenameBoardRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_renameBoardInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _renameBoardInFlight = true;
    emit(state.copyWith(isRenamingBoard: true, boardRenameFailure: null));
    try {
      final result = await _boardsService.renameBoard(
        ownerId: ownerId,
        boardId: boardId,
        title: event.title,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isRenamingBoard: false, boardRenameFailure: failure),
        ),
        (_) => emit(
          state.copyWith(
            isRenamingBoard: false,
            boardRenamedNonce: state.boardRenamedNonce + 1,
          ),
        ),
      );
    } finally {
      _renameBoardInFlight = false;
    }
  }

  void _onBoardRenameFailureCleared(
    BoardDetailBoardRenameFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.boardRenameFailure != null) {
      emit(state.copyWith(boardRenameFailure: null));
    }
  }

  Future<void> _onDeleteBoard(
    BoardDetailDeleteBoardRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_deleteBoardInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _deleteBoardInFlight = true;
    emit(state.copyWith(isDeletingBoard: true, boardDeleteFailure: null));
    try {
      final result = await _boardsService.deleteBoard(
        ownerId: ownerId,
        boardId: boardId,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isDeletingBoard: false, boardDeleteFailure: failure),
        ),
        (_) => emit(state.copyWith(isDeletingBoard: false, boardDeleted: true)),
      );
    } finally {
      _deleteBoardInFlight = false;
    }
  }

  void _onBoardDeleteFailureCleared(
    BoardDetailBoardDeleteFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.boardDeleteFailure != null) {
      emit(state.copyWith(boardDeleteFailure: null));
    }
  }

  Future<void> _onRenameList(
    BoardDetailRenameListRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_renameListInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _renameListInFlight = true;
    emit(state.copyWith(isRenamingList: true, listRenameFailure: null));
    try {
      final result = await _service.renameList(
        ownerId: ownerId,
        boardId: boardId,
        listId: event.listId,
        title: event.title,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isRenamingList: false, listRenameFailure: failure),
        ),
        (_) => emit(
          state.copyWith(
            isRenamingList: false,
            listRenamedNonce: state.listRenamedNonce + 1,
          ),
        ),
      );
    } finally {
      _renameListInFlight = false;
    }
  }

  void _onListRenameFailureCleared(
    BoardDetailListRenameFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.listRenameFailure != null) {
      emit(state.copyWith(listRenameFailure: null));
    }
  }

  Future<void> _onDeleteList(
    BoardDetailDeleteListRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_deleteListInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _deleteListInFlight = true;
    emit(state.copyWith(isDeletingList: true, listDeleteFailure: null));
    try {
      final result = await _service.deleteList(
        ownerId: ownerId,
        boardId: boardId,
        listId: event.listId,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isDeletingList: false, listDeleteFailure: failure),
        ),
        (_) => emit(
          state.copyWith(
            isDeletingList: false,
            listDeletedNonce: state.listDeletedNonce + 1,
          ),
        ),
      );
    } finally {
      _deleteListInFlight = false;
    }
  }

  void _onListDeleteFailureCleared(
    BoardDetailListDeleteFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.listDeleteFailure != null) {
      emit(state.copyWith(listDeleteFailure: null));
    }
  }

  Future<void> _onUpdateCard(
    BoardDetailUpdateCardRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_updateCardInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _updateCardInFlight = true;
    emit(state.copyWith(isUpdatingCard: true, cardUpdateFailure: null));
    try {
      final result = await _service.updateCard(
        ownerId: ownerId,
        boardId: boardId,
        cardId: event.cardId,
        title: event.title,
        description: event.description,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isUpdatingCard: false, cardUpdateFailure: failure),
        ),
        (_) => emit(
          state.copyWith(
            isUpdatingCard: false,
            cardUpdatedNonce: state.cardUpdatedNonce + 1,
          ),
        ),
      );
    } finally {
      _updateCardInFlight = false;
    }
  }

  void _onCardUpdateFailureCleared(
    BoardDetailCardUpdateFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.cardUpdateFailure != null) {
      emit(state.copyWith(cardUpdateFailure: null));
    }
  }

  Future<void> _onDeleteCard(
    BoardDetailDeleteCardRequested event,
    Emitter<BoardDetailState> emit,
  ) async {
    if (_deleteCardInFlight) {
      return;
    }
    final ownerId = _ownerId;
    final boardId = _boardId;
    if (ownerId == null || boardId == null) {
      return;
    }
    _deleteCardInFlight = true;
    emit(state.copyWith(isDeletingCard: true, cardDeleteFailure: null));
    try {
      final result = await _service.deleteCard(
        ownerId: ownerId,
        boardId: boardId,
        cardId: event.cardId,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) => emit(
          state.copyWith(isDeletingCard: false, cardDeleteFailure: failure),
        ),
        (_) => emit(
          state.copyWith(
            isDeletingCard: false,
            cardDeletedNonce: state.cardDeletedNonce + 1,
          ),
        ),
      );
    } finally {
      _deleteCardInFlight = false;
    }
  }

  void _onCardDeleteFailureCleared(
    BoardDetailCardDeleteFailureCleared event,
    Emitter<BoardDetailState> emit,
  ) {
    if (state.cardDeleteFailure != null) {
      emit(state.copyWith(cardDeleteFailure: null));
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
        (failure) =>
            emit(state.copyWith(detail: previous, moveFailure: failure)),
        (_) {
          if (watched != null && _sameArrangement(optimistic, watched)) {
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
