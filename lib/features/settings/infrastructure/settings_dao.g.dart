// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_dao.dart';

// ignore_for_file: type=lint
mixin _$SettingsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BackupSettingsTableTable get backupSettingsTable =>
      attachedDatabase.backupSettingsTable;
  $UsersTable get users => attachedDatabase.users;
  $UserSettingsTableTable get userSettingsTable =>
      attachedDatabase.userSettingsTable;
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
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$UserSettingsTableTableTableManager get userSettingsTable =>
      $$UserSettingsTableTableTableManager(
        _db.attachedDatabase,
        _db.userSettingsTable,
      );
}
