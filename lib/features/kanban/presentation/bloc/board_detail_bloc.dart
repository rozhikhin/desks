import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';

/// Open board for `/boards/:boardId`.
///
/// [BoardDetailStarted] is left on the default concurrent transformer so
/// create events are not stuck behind `emit.forEach`. Column and card
/// creates each have their own in-flight flag. `sequential()` is reserved
/// for later reorder and move events.
final class BoardDetailBloc extends Bloc<BoardDetailEvent, BoardDetailState> {
  /// The only collaborator is [BoardDetailService].
  new(this._service) : super(const BoardDetailState()) {
    on<BoardDetailStarted>(_onStarted);
    on<BoardDetailCreateListRequested>(_onCreateList);
    on<BoardDetailCreateCardRequested>(_onCreateCard);
    on<BoardDetailListFailureCleared>(_onListFailureCleared);
    on<BoardDetailCardFailureCleared>(_onCardFailureCleared);
  }

  final BoardDetailService _service;
  UniqueId? _ownerId;
  UniqueId? _boardId;
  var _watching = false;
  var _listInFlight = false;
  var _cardInFlight = false;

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
        (detail) => state.copyWith(
          isLoading: false,
          notFound: false,
          loadFailure: null,
          detail: detail,
        ),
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
}
