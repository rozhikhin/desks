import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/i_user_preferences_repository.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:desks/features/settings/infrastructure/settings_dao.dart';
import 'package:fpdart/fpdart.dart';

/// SQLite-backed implementation of [IUserPreferencesRepository].
final class SqliteUserPreferencesRepository
    implements IUserPreferencesRepository {
  /// Wraps `settingsDao` and logs storage errors to `logger`.
  const new({
    required this._settingsDao,
    this._logger = const AppLogger.noop(),
  });

  final SettingsDao _settingsDao;
  final AppLogger _logger;

  @override
  Stream<Either<SettingsFailure, UserPreferences>> watch(UniqueId userId) {
    return _settingsDao
        .watchUserSettings(userId.getOrCrash())
        .map<Either<SettingsFailure, UserPreferences>>(
          (row) => Right(
            row == null
                ? UserPreferences.defaults
                : UserPreferences(showTodayBoard: row.showTodayBoard),
          ),
        )
        .transform(
          StreamTransformer<
            Either<SettingsFailure, UserPreferences>,
            Either<SettingsFailure, UserPreferences>
          >.fromHandlers(
            handleError: (error, stackTrace, sink) {
              _logger.error(
                'Failed to watch user preferences',
                error,
                stackTrace,
              );
              sink.add(const Left(SettingsFailure.databaseFailure()));
            },
          ),
        );
  }

  @override
  Future<Either<SettingsFailure, UserPreferences>> load(UniqueId userId) async {
    try {
      final row = await _settingsDao.loadUserSettings(userId.getOrCrash());
      if (row == null) {
        return const Right(UserPreferences.defaults);
      }
      return Right(UserPreferences(showTodayBoard: row.showTodayBoard));
    } on Object catch (error, stackTrace) {
      _logger.error('Failed to load user preferences', error, stackTrace);
      return const Left(SettingsFailure.databaseFailure());
    }
  }

  @override
  Future<Either<SettingsFailure, Unit>> setShowTodayBoard({
    required UniqueId userId,
    required bool enabled,
  }) async {
    try {
      await _settingsDao.saveShowTodayBoard(
        userId: userId.getOrCrash(),
        showTodayBoard: enabled,
      );
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _logger.error('Failed to save user preferences', error, stackTrace);
      return const Left(SettingsFailure.databaseFailure());
    }
  }
}
