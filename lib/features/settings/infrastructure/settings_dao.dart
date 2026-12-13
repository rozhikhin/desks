import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/tables.dart';
import 'package:drift/drift.dart';

part 'settings_dao.g.dart';

/// Reads and upserts `backup_settings` (`id = 1`) and `user_settings`.
@DriftAccessor(tables: [BackupSettingsTable, UserSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  /// [attachedDatabase] is the open application database.
  new(super.attachedDatabase);

  /// Singleton primary key for `backup_settings`.
  static const int singletonRowId = 1;

  /// Stored backup settings row, or `null` before first save.
  Future<BackupSettingsRow?> loadBackupSettings() {
    final query = select(backupSettingsTable)
      ..where((row) => row.id.equals(singletonRowId));
    return query.getSingleOrNull();
  }

  /// Inserts or replaces the singleton backup settings row (`id = 1`).
  Future<void> saveBackupSettings({
    required bool isEnabled,
    required String directoryPath,
    required bool backupOnStartup,
    required int retentionDays,
  }) async {
    await into(backupSettingsTable).insertOnConflictUpdate(
      BackupSettingsTableCompanion(
        id: const Value<int>(singletonRowId),
        isEnabled: Value<bool>(isEnabled),
        directoryPath: Value<String>(directoryPath),
        backupOnStartup: Value<bool>(backupOnStartup),
        retentionDays: Value<int>(retentionDays),
      ),
    );
  }

  /// Watches stored workspace preferences for [userId], or `null` before
  /// first save.
  Stream<UserSettingsRow?> watchUserSettings(String userId) {
    final query = select(userSettingsTable)
      ..where((row) => row.userId.equals(userId));
    return query.watchSingleOrNull();
  }

  /// Stored workspace preferences row for [userId], or `null` before first
  /// save.
  Future<UserSettingsRow?> loadUserSettings(String userId) {
    final query = select(userSettingsTable)
      ..where((row) => row.userId.equals(userId));
    return query.getSingleOrNull();
  }

  /// Inserts or replaces workspace preferences for [userId].
  Future<void> saveShowTodayBoard({
    required String userId,
    required bool showTodayBoard,
  }) async {
    await into(userSettingsTable).insertOnConflictUpdate(
      UserSettingsTableCompanion(
        userId: Value<String>(userId),
        showTodayBoard: Value<bool>(showTodayBoard),
      ),
    );
  }
}
