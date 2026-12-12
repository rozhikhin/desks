import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/settings/spec.md — Requirement: Тексты UI и таблица '
      'ошибок BackupFailure', () {
    test('maps every BackupFailure variant 1-to-1 to Russian text', () {
      final expected = <BackupFailure, String>{
        const BackupFailure.backupDisabled(): 'Резервное копирование отключено',
        const BackupFailure.emptyDirectoryPath():
            'Укажите каталог для резервных копий',
        const BackupFailure.invalidDirectoryPath():
            'Укажите корректный абсолютный путь к каталогу',
        const BackupFailure.invalidRetentionDays():
            'Укажите срок хранения от 1 до 3650 дней',
        const BackupFailure.directoryNotAccessible():
            'Не удалось открыть или создать каталог резервных копий',
        const BackupFailure.backupAlreadyInProgress():
            'Резервное копирование уже выполняется',
        const BackupFailure.backupFailed():
            'Не удалось создать резервную копию базы данных',
        const BackupFailure.databaseFailure():
            'Не удалось сохранить или прочитать настройки',
        const BackupFailure.emptyRestoreFilePath():
            'Укажите файл резервной копии',
        const BackupFailure.invalidRestoreFilePath():
            'Укажите корректный абсолютный путь к файлу',
        const BackupFailure.restoreFileNotFound():
            'Выбранный файл резервной копии не найден',
        const BackupFailure.restoreFileNotAccessible():
            'Не удалось прочитать выбранный файл резервной копии',
        const BackupFailure.cannotRestoreFromActiveDatabase():
            'Нельзя восстановить базу данных из текущего рабочего файла',
        const BackupFailure.invalidBackupFile():
            'Выбранный файл не является корректной резервной копией Desks',
        const BackupFailure.unsupportedBackupSchemaVersion():
            'Резервная копия создана более новой версией Desks. '
            'Обновите приложение.',
        const BackupFailure.restoreAlreadyInProgress():
            'Восстановление базы данных уже выполняется',
        const BackupFailure.restoreFailed():
            'Не удалось восстановить базу данных из резервной копии',
      };

      for (final entry in expected.entries) {
        expect(mapBackupFailureToMessage(entry.key), entry.value);
      }
    });

    test(
      'maps every DirectoryPickerFailure variant 1-to-1 to Russian text',
      () {
        expect(
          mapDirectoryPickerFailureToMessage(
            DirectoryPickerFailure.unavailable,
          ),
          'Не удалось открыть диалог выбора каталога. Введите путь вручную.',
        );
      },
    );

    test('maps every FilePickerFailure variant 1-to-1 to Russian text', () {
      expect(
        mapFilePickerFailureToMessage(FilePickerFailure.unavailable),
        'Не удалось открыть диалог выбора файла. Введите путь вручную.',
      );
    });
  });
}
