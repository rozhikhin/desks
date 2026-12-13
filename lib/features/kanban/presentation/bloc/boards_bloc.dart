import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_event.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Board list and DnD ordering coordinator for `/boards`.
///
/// [BoardsStarted] stays on the default concurrent transformer so
/// `emit.forEach` does not block reorder events. [BoardsReorderRequested] uses
/// `sequential()`, so each calculation sees the board order left by the
/// previous one.
final class BoardsBloc extends Bloc<BoardsEvent, BoardsState> {
  /// The only collaborator is [BoardsService].
  new(this._service) : super(const BoardsState()) {
    on<BoardsStarted>(_onStarted);
    on<BoardsReorderRequested>(_onReorderRequested, transformer: sequential());
    on<BoardsReorderFailureCleared>(_onReorderFailureCleared);
  }

  final BoardsService _service;
  UniqueId? _ownerId;
  var _watching = false;
  var _orderDepth = 0;

  /// Board snapshot received while a reorder is awaiting SQLite.
  List<Board>? _watchedDuringOrder;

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
        (boards) {
          if (_orderDepth > 0) {
            _watchedDuringOrder = boards;
            return state.copyWith(isLoading: false, loadFailure: null);
          }
          return state.copyWith(
            isLoading: false,
            boards: boards,
            loadFailure: null,
          );
        },
      ),
    );
  }

  void _onReorderFailureCleared(
    BoardsReorderFailureCleared event,
    Emitter<BoardsState> emit,
  ) {
    if (state.reorderFailure != null) {
      emit(state.copyWith(reorderFailure: null));
    }
  }

  Future<void> _onReorderRequested(
    BoardsReorderRequested event,
    Emitter<BoardsState> emit,
  ) async {
    final ownerId = _ownerId;
    final boards = state.boards;
    if (ownerId == null || boards.isEmpty) {
      return;
    }

    final sourceIndex = boards.indexWhere((board) => board.id == event.boardId);
    if (sourceIndex < 0 || event.targetIndex == sourceIndex) {
      return;
    }

    final optimistic = _reorderedBoards(boards, sourceIndex, event.targetIndex);
    if (optimistic == null) {
      return;
    }

    _orderDepth++;
    _watchedDuringOrder = null;
    emit(state.copyWith(boards: optimistic, reorderFailure: null));
    try {
      final result = await _service.reorderBoards(
        ownerId: ownerId,
        boardId: event.boardId,
        targetIndex: event.targetIndex,
      );
      if (emit.isDone) {
        return;
      }
      final watched = _watchedDuringOrder;
      _watchedDuringOrder = null;
      result.match(
        (failure) => emit(
          state.copyWith(boards: watched ?? boards, reorderFailure: failure),
        ),
        (_) {
          if (watched != null &&
              (_sameBoardOrder(optimistic, watched) ||
                  !_sameBoardOrder(boards, watched))) {
            emit(state.copyWith(boards: watched));
          }
        },
      );
    } finally {
      _orderDepth--;
    }
  }
}

List<Board>? _reorderedBoards(
  List<Board> boards,
  int sourceIndex,
  int targetIndex,
) {
  final last = boards.length - 1;
  if (targetIndex < 0 || targetIndex > last) {
    return null;
  }
  final updated = [...boards];
  final moved = updated.removeAt(sourceIndex);
  updated.insert(targetIndex, moved);
  return List<Board>.unmodifiable(updated);
}

bool _sameBoardOrder(List<Board> left, List<Board> right) {
  if (left.length != right.length) {
    return false;
  }
  for (var index = 0; index < left.length; index++) {
    if (left[index].id != right[index].id) {
      return false;
    }
  }
  return true;
}
