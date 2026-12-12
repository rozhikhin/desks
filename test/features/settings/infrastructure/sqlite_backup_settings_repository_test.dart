import 'package:desks/core/database/app_database.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  group('openspec/specs/settings/spec.md — SqliteBackupSettingsRepository', () {
    test('Scenario: Состояние по умолчанию на чистой установке — returns '
        'defaults (disabled, manual, 30 days) before first save', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = SqliteBackupSettingsRepository(
        settingsDao: database.settingsDao,
      );

      final loaded = await repository.load();
      expect(
        loaded,
        const Right<BackupFailure, BackupSettings>(BackupSettings.defaults),
      );
    });

    test(
      'Scenario: Отключение резервного копирования сохраняет прежние '
      'настройки — upsert updates singleton row without losing fields',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        final repository = SqliteBackupSettingsRepository(
          settingsDao: database.settingsDao,
        );

        const enabled = BackupSettings(
          isEnabled: true,
          directoryPath: '/home/alex/backups',
          backupOnStartup: true,
          retentionDays: 14,
        );
        expect(
          await repository.save(enabled),
          const Right<BackupFailure, Unit>(unit),
        );
        expect(
          await repository.load(),
          const Right<BackupFailure, BackupSettings>(enabled),
        );

        final disabled = enabled.copyWith(isEnabled: false);
        expect(
          await repository.save(disabled),
          const Right<BackupFailure, Unit>(unit),
        );
        expect(
          await repository.load(),
          Right<BackupFailure, BackupSettings>(disabled),
        );
      },
    );

    test('returns BackupFailure.databaseFailure after DB is closed', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final repository = SqliteBackupSettingsRepository(
        settingsDao: database.settingsDao,
      );
      await database.customSelect('SELECT 1').get();
      await database.close();

      expect(
        await repository.load(),
        const Left<BackupFailure, BackupSettings>(
          BackupFailure.databaseFailure(),
        ),
      );
      expect(
        await repository.save(BackupSettings.defaults),
        const Left<BackupFailure, Unit>(BackupFailure.databaseFailure()),
      );
    });
  });
}
