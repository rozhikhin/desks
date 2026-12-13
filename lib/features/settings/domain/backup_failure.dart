import 'package:desks/core/domain/failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_failure.freezed.dart';

/// Typed failure for backup configuration and execution operations.
///
/// Mapped 1-to-1 to Russian UI strings in `openspec/specs/settings/spec.md`.
@freezed
sealed class BackupFailure with _$BackupFailure implements Failure {
  const new _();

  const factory backupDisabled() = BackupDisabled;

  const factory emptyDirectoryPath() = EmptyDirectoryPath;

  const factory invalidDirectoryPath() = InvalidDirectoryPath;

  const factory invalidRetentionDays() = InvalidRetentionDays;

  const factory directoryNotAccessible() = DirectoryNotAccessible;

  const factory backupAlreadyInProgress() = BackupAlreadyInProgress;

  const factory backupFailed() = BackupFailed;

  const factory databaseFailure() = BackupDatabaseFailure;

  const factory emptyRestoreFilePath() = EmptyRestoreFilePath;

  const factory invalidRestoreFilePath() = InvalidRestoreFilePath;

  const factory restoreFileNotFound() = RestoreFileNotFound;

  const factory restoreFileNotAccessible() = RestoreFileNotAccessible;

  const factory cannotRestoreFromActiveDatabase() =
      CannotRestoreFromActiveDatabase;

  const factory invalidBackupFile() = InvalidBackupFile;

  const factory unsupportedBackupSchemaVersion() =
      UnsupportedBackupSchemaVersion;

  const factory restoreAlreadyInProgress() = RestoreAlreadyInProgress;

  const factory restoreFailed() = RestoreFailed;
}
