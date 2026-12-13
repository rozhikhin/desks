import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:fpdart/fpdart.dart';

/// Persistence port for per-user workspace preferences.
abstract interface class IUserPreferencesRepository {
  /// Watches stored preferences for [userId], emitting
  /// [UserPreferences.defaults] when no row exists yet.
  Stream<Either<SettingsFailure, UserPreferences>> watch(UniqueId userId);

  /// Loads stored preferences for [userId], or [UserPreferences.defaults].
  Future<Either<SettingsFailure, UserPreferences>> load(UniqueId userId);

  /// Atomically stores [enabled] for `showTodayBoard` of [userId].
  Future<Either<SettingsFailure, Unit>> setShowTodayBoard({
    required UniqueId userId,
    required bool enabled,
  });
}
