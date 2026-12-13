import 'package:desks/core/streams/paired_streams.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_event.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_state.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

/// Coordinates the reactive `/boards/today` projection and preference guard.
final class TodayBoardBloc extends Bloc<TodayBoardEvent, TodayBoardState> {
  /// Collaborates with [TodayBoardService] and [UserPreferencesService].
  new(this._todayBoardService, this._preferencesService)
    : super(const TodayBoardState()) {
    on<TodayBoardStarted>(_onStarted);
  }

  final TodayBoardService _todayBoardService;
  final UserPreferencesService _preferencesService;
  var _watching = false;

  Future<void> _onStarted(
    TodayBoardStarted event,
    Emitter<TodayBoardState> emit,
  ) {
    if (_watching) {
      return Future<void>.value();
    }
    _watching = true;

    return emit.forEach<
      PairedStreamUpdate<
        Either<KanbanFailure, TodayBoard>,
        Either<SettingsFailure, UserPreferences>
      >
    >(
      watchPairedStreams(
        _todayBoardService.watchTodayBoard(event.ownerId),
        _preferencesService.watchPreferences(event.ownerId),
        emitSecondEarly: (either) =>
            either.match((_) => true, (prefs) => !prefs.showTodayBoard),
      ),
      onData: (update) => switch (update) {
        PairedInitial(:final first, :final second) => _applyPreferences(
          _applyBoard(state, first),
          second,
        ),
        PairedFirstUpdate(:final value) => _applyBoard(state, value),
        PairedSecondUpdate(:final value) => _applyPreferences(state, value),
      },
    );
  }

  TodayBoardState _applyBoard(
    TodayBoardState current,
    Either<KanbanFailure, TodayBoard> snapshot,
  ) {
    return snapshot.match(
      (failure) => current.copyWith(isLoading: false, loadFailure: failure),
      (board) =>
          current.copyWith(isLoading: false, board: board, loadFailure: null),
    );
  }

  TodayBoardState _applyPreferences(
    TodayBoardState current,
    Either<SettingsFailure, UserPreferences> either,
  ) {
    return either.match(
      (failure) =>
          current.copyWith(isLoading: false, preferencesFailure: failure),
      (prefs) => current.copyWith(
        isLoading: false,
        isDisabled: !prefs.showTodayBoard,
        preferencesFailure: null,
      ),
    );
  }
}
