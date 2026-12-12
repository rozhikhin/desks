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
  });
}
