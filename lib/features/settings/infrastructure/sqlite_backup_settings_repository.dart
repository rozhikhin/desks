import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/i_backup_settings_repository.dart';
import 'package:desks/features/settings/infrastructure/settings_dao.dart';
import 'package:fpdart/fpdart.dart';

/// SQLite-backed implementation of [IBackupSettingsRepository].
final class SqliteBackupSettingsRepository
    implements IBackupSettingsRepository {
  /// Wraps `settingsDao` and logs storage errors to `logger`.
  const new({
    required this._settingsDao,
    this._logger = const AppLogger.noop(),
  });

  final SettingsDao _settingsDao;
  final AppLogger _logger;

  @override
  Future<Either<BackupFailure, BackupSettings>> load() async {
    try {
      final row = await _settingsDao.loadBackupSettings();
      if (row == null) {
        return const Right(BackupSettings.defaults);
      }
      return Right(
        BackupSettings(
          isEnabled: row.isEnabled,
          directoryPath: row.directoryPath,
          backupOnStartup: row.backupOnStartup,
          retentionDays: row.retentionDays,
        ),
      );
    } on Object catch (error, stackTrace) {
      _logger.error('Failed to load backup settings', error, stackTrace);
      return const Left(BackupFailure.databaseFailure());
    }
  }

  @override
  Future<Either<BackupFailure, Unit>> save(BackupSettings settings) async {
    try {
      await _settingsDao.saveBackupSettings(
        isEnabled: settings.isEnabled,
        directoryPath: settings.directoryPath,
        backupOnStartup: settings.backupOnStartup,
        retentionDays: settings.retentionDays,
      );
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _logger.error('Failed to save backup settings', error, stackTrace);
      return const Left(BackupFailure.databaseFailure());
    }
  }
}
