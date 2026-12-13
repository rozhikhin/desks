import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_preferences.freezed.dart';

/// Per-user workspace preferences stored in `user_settings`.
@freezed
sealed class UserPreferences with _$UserPreferences {
  /// Defaults to hiding the virtual «Сегодня» board.
  const factory({@Default(false) bool showTodayBoard}) = _UserPreferences;

  /// Default preferences when no row exists for the user.
  static const UserPreferences defaults = UserPreferences();
}
