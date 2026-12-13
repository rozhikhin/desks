import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_preferences_cubit.freezed.dart';

/// UI state for the «Рабочее пространство» section on `/settings`.
@freezed
sealed class UserPreferencesState with _$UserPreferencesState {
  /// Defaults to loading before the first stream snapshot arrives.
  const factory({
    @Default(true) bool isLoading,
    @Default(false) bool showTodayBoard,
    @Default(false) bool isSaving,
    SettingsFailure? failure,
  }) = _UserPreferencesState;
}

/// Manages per-user workspace preferences (auto-save toggle for «Сегодня»).
final class UserPreferencesCubit extends Cubit<UserPreferencesState> {
  /// Subscribes to preferences for `userId`.
  new({
    required UserPreferencesService preferencesService,
    required this._userId,
  }) : _service = preferencesService,
       super(const UserPreferencesState());

  final UserPreferencesService _service;
  final UniqueId _userId;
  StreamSubscription<Either<SettingsFailure, UserPreferences>>? _sub;

  /// Begins watching persisted preferences for [_userId].
  void start() {
    if (_sub != null) {
      return;
    }
    _sub = _service.watchPreferences(_userId).listen((either) {
      if (isClosed || state.isSaving) {
        return;
      }
      either.match(
        (failure) => emit(state.copyWith(isLoading: false, failure: failure)),
        (prefs) => emit(
          state.copyWith(
            isLoading: false,
            showTodayBoard: prefs.showTodayBoard,
            failure: null,
          ),
        ),
      );
    });
  }

  /// Immediately persists [enabled] for «Формировать список Сегодня».
  Future<void> toggleShowTodayBoard(bool enabled) async {
    if (state.isLoading || state.isSaving) {
      return;
    }
    final previous = state.showTodayBoard;
    emit(
      state.copyWith(showTodayBoard: enabled, isSaving: true, failure: null),
    );
    final result = await _service.setShowTodayBoard(
      userId: _userId,
      enabled: enabled,
    );
    if (isClosed) {
      return;
    }
    result.match(
      (failure) {
        emit(
          state.copyWith(
            showTodayBoard: previous,
            isSaving: false,
            failure: failure,
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            showTodayBoard: enabled,
            isSaving: false,
            failure: null,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    await super.close();
  }
}
