import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:trello_clone/core/domain/failure.dart';

part 'database_bootstrap_failure.freezed.dart';

/// Fatal startup failure. The application must not mount `GoRouter`.
///
/// `app.db` is left untouched. Presentation maps each variant to the
/// Russian fatal-error screen.
@freezed
sealed class DatabaseBootstrapFailure
    with _$DatabaseBootstrapFailure
    implements Failure {
  /// `sqlite3.open` failed, or the parent directory could not be created.
  const factory openFailed({required String dbPath, required String message}) =
      DatabaseOpenFailed;

  /// The file is empty, `PRAGMA quick_check` failed, or it threw.
  const factory corruptedDatabase({
    required String dbPath,
    required String message,
  }) = DatabaseCorrupted;

  /// The pre-migration copy did not finish. The `.tmp` file is removed.
  const factory backupFailed({
    required String dbPath,
    required String backupPath,
    required String message,
  }) = DatabaseBackupFailed;

  /// The injected migration threw after a successful pre-migration backup.
  const factory migrationFailed({
    required String dbPath,
    required int fromVersion,
    required int toVersion,
    required String message,
  }) = DatabaseMigrationFailed;

  /// `PRAGMA user_version` is newer than this build's schema.
  const factory unsupportedSchemaVersion({
    required String dbPath,
    required int userVersion,
    required int targetSchemaVersion,
  }) = DatabaseUnsupportedSchemaVersion;
}
