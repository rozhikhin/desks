import 'package:desks/features/settings/domain/settings_failure.dart';

/// Maps typed [SettingsFailure] values 1-to-1 to Russian UI messages from
/// `openspec/specs/settings/spec.md`.
String mapSettingsFailureToMessage(SettingsFailure failure) {
  return switch (failure) {
    SettingsDatabaseFailure() => 'Не удалось сохранить или прочитать настройки',
  };
}
