import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_settings.freezed.dart';

/// Application-wide database backup configuration stored in `backup_settings`.
@freezed
sealed class BackupSettings with _$BackupSettings {
  /// Defaults: disabled, empty directory, manual mode, keep backups 30 days.
  const factory({
    @Default(false) bool isEnabled,
    @Default('') String directoryPath,
    @Default(false) bool backupOnStartup,
    @Default(RetentionDays.defaultDays) int retentionDays,
  }) = _BackupSettings;

  /// Default configuration for fresh installations and migrated `v1` databases.
  static const BackupSettings defaults = BackupSettings();
}
