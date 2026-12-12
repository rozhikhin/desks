import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:fpdart/fpdart.dart';

/// Persistence port for application-wide backup settings.
abstract interface class IBackupSettingsRepository {
  /// Loads stored backup settings, or [BackupSettings.defaults] if unset.
  Future<Either<BackupFailure, BackupSettings>> load();

  /// Persists [settings] atomically.
  Future<Either<BackupFailure, Unit>> save(BackupSettings settings);
}
