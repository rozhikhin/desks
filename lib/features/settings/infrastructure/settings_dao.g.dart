// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_dao.dart';

// ignore_for_file: type=lint
mixin _$SettingsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BackupSettingsTableTable get backupSettingsTable =>
      attachedDatabase.backupSettingsTable;
  SettingsDaoManager get managers => SettingsDaoManager(this);
}

class SettingsDaoManager {
  final _$SettingsDaoMixin _db;
  SettingsDaoManager(this._db);
  $$BackupSettingsTableTableTableManager get backupSettingsTable =>
      $$BackupSettingsTableTableTableManager(
        _db.attachedDatabase,
        _db.backupSettingsTable,
      );
}
