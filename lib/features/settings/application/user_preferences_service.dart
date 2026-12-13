import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/domain/i_user_preferences_repository.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:fpdart/fpdart.dart';

/// Coordinates per-user workspace preferences.
///
/// Not `final`: presentation tests implement it with mocktail.
class UserPreferencesService {
  /// The only collaborator is [IUserPreferencesRepository].
  new(this._repository);

  final IUserPreferencesRepository _repository;

  /// Watches preferences for [userId].
  Stream<Either<SettingsFailure, UserPreferences>> watchPreferences(
    UniqueId userId,
  ) {
    return _repository.watch(userId);
  }

  /// Loads preferences for [userId].
  Future<Either<SettingsFailure, UserPreferences>> loadPreferences(
    UniqueId userId,
  ) {
    return _repository.load(userId);
  }

  /// Persists the «Формировать список Сегодня» setting for [userId].
  Future<Either<SettingsFailure, Unit>> setShowTodayBoard({
    required UniqueId userId,
    required bool enabled,
  }) {
    return _repository.setShowTodayBoard(userId: userId, enabled: enabled);
  }
}
