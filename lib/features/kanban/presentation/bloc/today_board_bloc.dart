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

    var boardLoaded = false;
    var prefsLoaded = false;
    var latestDisabled = false;
    TodayBoard? latestBoard;
    KanbanFailure? latestFailure;

    return Future.wait<void>([
      emit.onEach<Either<KanbanFailure, TodayBoard>>(
        _todayBoardService.watchTodayBoard(event.ownerId),
        onData: (snapshot) {
          boardLoaded = true;
          snapshot.match(
            (failure) {
              latestFailure = failure;
            },
            (board) {
              latestBoard = board;
              latestFailure = null;
            },
          );
          if (!prefsLoaded) {
            return;
          }
          emit(
            state.copyWith(
              isLoading: false,
              isDisabled: latestDisabled,
              board: latestBoard,
              loadFailure: latestFailure,
            ),
          );
        },
      ),
      emit.onEach<Either<SettingsFailure, UserPreferences>>(
        _preferencesService.watchPreferences(event.ownerId),
        onData: (either) {
          prefsLoaded = true;
          latestDisabled = either.match(
            (_) => true,
            (prefs) => !prefs.showTodayBoard,
          );
          if (latestDisabled) {
            emit(
              state.copyWith(
                isLoading: false,
                isDisabled: true,
                board: latestBoard,
                loadFailure: latestFailure,
              ),
            );
            return;
          }
          if (!boardLoaded) {
            return;
          }
          emit(
            state.copyWith(
              isLoading: false,
              isDisabled: false,
              board: latestBoard,
              loadFailure: latestFailure,
            ),
          );
        },
      ),
    ]);
  }
}
