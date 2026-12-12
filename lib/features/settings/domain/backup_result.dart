import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_result.freezed.dart';

/// Outcome of a completed database backup and post-backup retention sweep.
@freezed
sealed class BackupResult with _$BackupResult {
  /// [backupFilePath] is the finalized verified `.db` snapshot path.
  const factory({
    required String backupFilePath,
    required DateTime createdAtUtc,
    required int deletedExpiredCount,
    @Default(0) int failedDeleteCount,
  }) = _BackupResult;
}
