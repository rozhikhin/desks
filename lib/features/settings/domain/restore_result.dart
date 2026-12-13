import 'package:freezed_annotation/freezed_annotation.dart';

part 'restore_result.freezed.dart';

/// Outcome of a completed database restore operation.
@freezed
sealed class RestoreResult with _$RestoreResult {
  /// Describes the restored snapshot, schema migration status, and safety copy.
  const factory({
    required String sourceFilePath,
    required int restoredSchemaVersion,
    required bool migrated,
    String? safetyBackupPath,
  }) = _RestoreResult;
}
