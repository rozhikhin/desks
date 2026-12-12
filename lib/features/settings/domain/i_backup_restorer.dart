import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:fpdart/fpdart.dart';

/// Port that verifies a SQLite backup file, saves a safety copy, and
/// atomically restores `app.db` with optional live app reload.
abstract interface class IBackupRestorer {
  /// Restores the database from [backupFilePath].
  Future<Either<BackupFailure, RestoreResult>> restoreBackup({
    required BackupFilePath backupFilePath,
  });
}
