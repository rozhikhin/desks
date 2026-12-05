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
    on<BoardsRenameBoardRequested>(_onRenameBoard);
    on<BoardsRenameFailureCleared>(_onRenameFailureCleared);
    on<BoardsDeleteBoardRequested>(_onDeleteBoard);
    on<BoardsDeleteFailureCleared>(_onDeleteFailureCleared);
  }

  final BoardsService _service;
  UniqueId? _ownerId;
  var _watching = false;
  var _createInFlight = false;
  var _renameInFlight = false;
  var _deleteInFlight = false;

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

  Future<void> _onRenameBoard(
    BoardsRenameBoardRequested event,
    Emitter<BoardsState> emit,
  ) async {
    if (_renameInFlight) {
      return;
    }
    final ownerId = _ownerId;
    if (ownerId == null) {
      return;
    }
    _renameInFlight = true;
    emit(state.copyWith(isRenaming: true, renameFailure: null));
    try {
      final result = await _service.renameBoard(
        ownerId: ownerId,
        boardId: event.boardId,
        title: event.title,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) =>
            emit(state.copyWith(isRenaming: false, renameFailure: failure)),
        (_) => emit(
          state.copyWith(
            isRenaming: false,
            renamedNonce: state.renamedNonce + 1,
          ),
        ),
      );
    } finally {
      _renameInFlight = false;
    }
  }

  void _onRenameFailureCleared(
    BoardsRenameFailureCleared event,
    Emitter<BoardsState> emit,
  ) {
    if (state.renameFailure != null) {
      emit(state.copyWith(renameFailure: null));
    }
  }

  Future<void> _onDeleteBoard(
    BoardsDeleteBoardRequested event,
    Emitter<BoardsState> emit,
  ) async {
    if (_deleteInFlight) {
      return;
    }
    final ownerId = _ownerId;
    if (ownerId == null) {
      return;
    }
    _deleteInFlight = true;
    emit(state.copyWith(isDeleting: true, deleteFailure: null));
    try {
      final result = await _service.deleteBoard(
        ownerId: ownerId,
        boardId: event.boardId,
      );
      if (emit.isDone) {
        return;
      }
      result.match(
        (failure) =>
            emit(state.copyWith(isDeleting: false, deleteFailure: failure)),
        (_) => emit(
          state.copyWith(
            isDeleting: false,
            deletedNonce: state.deletedNonce + 1,
          ),
        ),
      );
    } finally {
      _deleteInFlight = false;
    }
  }

  void _onDeleteFailureCleared(
    BoardsDeleteFailureCleared event,
    Emitter<BoardsState> emit,
  ) {
    if (state.deleteFailure != null) {
      emit(state.copyWith(deleteFailure: null));
    }
  }
}
