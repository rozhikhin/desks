import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_event.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Board list for `/boards`.
///
/// [BoardsStarted] stays on the default concurrent transformer.
final class BoardsBloc extends Bloc<BoardsEvent, BoardsState> {
  /// The only collaborator is [BoardsService].
  new(this._service) : super(const BoardsState()) {
    on<BoardsStarted>(_onStarted);
  }

  final BoardsService _service;
  var _watching = false;

  Future<void> _onStarted(BoardsStarted event, Emitter<BoardsState> emit) {
    if (_watching) {
      return Future<void>.value();
    }
    _watching = true;
    return emit.forEach(
      _service.watchBoards(event.ownerId),
      onData: (snapshot) => snapshot.match(
        (failure) => state.copyWith(isLoading: false, loadFailure: failure),
        (boards) =>
            state.copyWith(isLoading: false, boards: boards, loadFailure: null),
      ),
    );
  }
}
