import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:fpdart/fpdart.dart';

/// Port that creates a verified database backup and prunes expired backups.
abstract interface class IBackupExecutor {
  /// Creates a consistent verified snapshot in [directoryPath] and, only after
  /// success, deletes backups older than [retentionDays] days.
  Future<Either<BackupFailure, BackupResult>> executeBackup({
    required BackupDirectoryPath directoryPath,
    required RetentionDays retentionDays,
  });
}
