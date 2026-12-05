import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_state.dart';

/// Board list for `/boards`.
///
/// [BoardsStarted] is left on the default concurrent transformer.
/// `sequential()` would hold [BoardsCreateBoardRequested] behind
/// `emit.forEach` for the whole subscription. Drag-and-drop will use
/// `sequential()` on a later task, not on this subscription.
final class BoardsBloc extends Bloc<BoardsEvent, BoardsState> {
  /// The only collaborator is [BoardsService].
  new(this._service) : super(const BoardsState()) {
    on<BoardsStarted>(_onStarted);
    on<BoardsCreateBoardRequested>(_onCreateBoard);
    on<BoardsSubmitFailureCleared>(_onSubmitFailureCleared);
  }

  final BoardsService _service;
  UniqueId? _ownerId;
  var _watching = false;
  var _createInFlight = false;

  Future<void> _onStarted(BoardsStarted event, Emitter<BoardsState> emit) {
    if (_watching) {
      return Future<void>.value();
    }
    _watching = true;
    _ownerId = event.ownerId;
    return emit.forEach(
      _service.watchBoards(event.ownerId),
      onData: (snapshot) => snapshot.match(
        (failure) => state.copyWith(isLoading: false, loadFailure: failure),
        (boards) =>
            state.copyWith(isLoading: false, boards: boards, loadFailure: null),
      ),
    );
  }

  Future<void> _onCreateBoard(
    BoardsCreateBoardRequested event,
    Emitter<BoardsState> emit,
  ) async {
    if (_createInFlight) {
      return;
    }
    final ownerId = _ownerId;
    if (ownerId == null) {
      return;
    }
    _createInFlight = true;
    emit(state.copyWith(isSubmitting: true, submitFailure: null));
    try {
      final result = await _service.createBoard(
        ownerId: ownerId,
        title: event.title,
        colorHex: event.colorHex,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) =>
            emit(state.copyWith(isSubmitting: false, submitFailure: failure)),
        (_) => emit(
          state.copyWith(
            isSubmitting: false,
            createdNonce: state.createdNonce + 1,
          ),
        ),
      );
    } finally {
      _createInFlight = false;
    }
  }

  void _onSubmitFailureCleared(
    BoardsSubmitFailureCleared event,
    Emitter<BoardsState> emit,
  ) {
    if (state.submitFailure != null) {
      emit(state.copyWith(submitFailure: null));
    }
  }
}
