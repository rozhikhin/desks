import 'dart:async';

import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/presentation/cubit/backup_settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockBackupService extends Mock implements BackupService;

final class _MockDirectoryPicker extends Mock implements IDirectoryPicker;

final class _MockBackupFilePicker extends Mock implements IBackupFilePicker;

void main() {
  late _MockBackupService service;
  late _MockDirectoryPicker picker;
  late _MockBackupFilePicker filePicker;
  late StreamController<BackupRunStatus> statusController;

  setUp(() {
    service = _MockBackupService();
    picker = _MockDirectoryPicker();
    filePicker = _MockBackupFilePicker();
    statusController = StreamController<BackupRunStatus>.broadcast();
    when(() => service.statusStream).thenAnswer((_) => statusController.stream);
    when(() => service.currentStatus).thenReturn(const BackupRunStatus.idle());
    when(() => service.isRunning).thenReturn(false);
    when(() => service.isRestoring).thenReturn(false);
  });

  tearDown(() async {
    await statusController.close();
  });

  group('openspec/specs/settings/spec.md — BackupSettingsCubit', () {
    test('loads default settings and blocks edits while disabled', () async {
      when(() => service.loadSettings())
          .thenAnswer((_) async => const Right(BackupSettings.defaults));

      final cubit = BackupSettingsCubit(
        backupService: service,
        directoryPicker: picker,
        filePicker: filePicker,
      );
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.isEnabled, isFalse);
      expect(cubit.state.directoryPath, '');
      expect(cubit.state.backupOnStartup, isFalse);
      expect(cubit.state.retentionDaysText, '30');

      // Edits while disabled are ignored.
      cubit
        ..directoryPathChanged('/tmp/ignored')
        ..backupOnStartupChanged(true)
        ..retentionDaysChanged('7');
      await cubit.pickDirectory();
      expect(await cubit.runManualBackup(), isFalse);

      expect(cubit.state.directoryPath, '');
      expect(cubit.state.backupOnStartup, isFalse);
      expect(cubit.state.retentionDaysText, '30');
      verifyNever(
        () => picker.pickDirectory(
          initialDirectory: any(named: 'initialDirectory'),
        ),
      );
      verifyNever(() => service.runManualBackup());
    });

    test(
      'Scenario: Кнопка ручного копирования недоступна при несохранённых '
      'изменениях — requires explicit save before running manual backup',
      () async {
        when(() => service.loadSettings())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        when(
          () => picker.pickDirectory(
            initialDirectory: any(named: 'initialDirectory'),
          ),
        ).thenAnswer((_) async => const Right('/home/alex/backups'));
        const saved = BackupSettings(
          isEnabled: true,
          directoryPath: '/home/alex/backups',
          backupOnStartup: true,
          retentionDays: 14,
        );
        when(
          () => service.saveSettings(
            isEnabled: true,
            directoryPath: '/home/alex/backups',
            backupOnStartup: true,
            retentionDaysInput: '14',
          ),
        ).thenAnswer((_) async => const Right(saved));
        final backupResult = BackupResult(
          backupFilePath: '/home/alex/backups/desks-backup-20261212T200000Z.db',
          createdAtUtc: DateTime.utc(2026, 12, 12, 20),
          deletedExpiredCount: 3,
        );
        when(() => service.runManualBackup())
            .thenAnswer((_) async => Right(backupResult));

        final cubit = BackupSettingsCubit(
          backupService: service,
          directoryPicker: picker,
          filePicker: filePicker,
        );
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.hasUnsavedChanges, isFalse);

        cubit.enabledChanged(true);
        await cubit.pickDirectory();
        cubit
          ..backupOnStartupChanged(true)
          ..retentionDaysChanged('14');
        expect(cubit.state.hasUnsavedChanges, isTrue);

        // Manual backup is refused while form has unsaved edits (Option B).
        expect(await cubit.runManualBackup(), isFalse);
        verifyNever(
          () => service.saveSettings(
            isEnabled: any(named: 'isEnabled'),
            directoryPath: any(named: 'directoryPath'),
            backupOnStartup: any(named: 'backupOnStartup'),
            retentionDaysInput: any(named: 'retentionDaysInput'),
          ),
        );
        verifyNever(() => service.runManualBackup());

        // Saving persists settings and unlocks manual backup.
        expect(await cubit.save(), isTrue);
        expect(cubit.state.hasUnsavedChanges, isFalse);
        expect(cubit.state.infoMessage, 'Настройки сохранены');

        expect(await cubit.runManualBackup(), isTrue);
        verify(
          () => service.saveSettings(
            isEnabled: true,
            directoryPath: '/home/alex/backups',
            backupOnStartup: true,
            retentionDaysInput: '14',
          ),
        ).called(1);
        verify(() => service.runManualBackup()).called(1);
        expect(
          cubit.state.infoMessage,
          'Резервная копия создана: desks-backup-20261212T200000Z.db. '
          'Удалено устаревших копий: 3.',
        );
        expect(cubit.state.warningMessage, isNull);
      },
    );

    test(
      'maps validation failures to field errors and surfaces picker failure',
      () async {
        when(() => service.loadSettings())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        when(
          () => picker.pickDirectory(
            initialDirectory: any(named: 'initialDirectory'),
          ),
        ).thenAnswer(
          (_) async => const Left(DirectoryPickerFailure.unavailable),
        );
        when(
          () => service.saveSettings(
            isEnabled: true,
            directoryPath: '',
            backupOnStartup: false,
            retentionDaysInput: '30',
          ),
        ).thenAnswer(
          (_) async => const Left(BackupFailure.emptyDirectoryPath()),
        );

        final cubit = BackupSettingsCubit(
          backupService: service,
          directoryPicker: picker,
          filePicker: filePicker,
        );
        addTearDown(cubit.close);

        await cubit.load();
        cubit.enabledChanged(true);
        await cubit.pickDirectory();
        expect(
          cubit.state.warningMessage,
          'Не удалось открыть диалог выбора каталога. Введите путь вручную.',
        );

        expect(await cubit.save(), isFalse);
        expect(
          cubit.state.directoryError,
          'Укажите каталог для резервных копий',
        );
      },
    );

    test(
      'Requirement: Восстановление базы данных — allows picking & validating '
      'restore file while backup disabled, surfaces failures and success',
      () async {
        when(() => service.loadSettings())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        when(
          () => filePicker.pickBackupFile(
            initialDirectory: any(named: 'initialDirectory'),
          ),
        ).thenAnswer((_) async => const Left(FilePickerFailure.unavailable));
        when(() => service.validateRestoreFilePath(''))
            .thenReturn(const Left(BackupFailure.emptyRestoreFilePath()));
        when(
          () => service.validateRestoreFilePath('/backups/desks-backup.db'),
        ).thenReturn(
          Right(BackupFilePath.fromTrustedString('/backups/desks-backup.db')),
        );
        const expectedResult = RestoreResult(
          sourceFilePath: '/backups/desks-backup.db',
          restoredSchemaVersion: 2,
          migrated: false,
          safetyBackupPath: '/data/app.db.pre-restore-20261213T100000Z',
        );
        when(() => service.restoreFromBackup('/backups/desks-backup.db'))
            .thenAnswer((_) async => const Right(expectedResult));

        final cubit = BackupSettingsCubit(
          backupService: service,
          directoryPicker: picker,
          filePicker: filePicker,
        );
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.isEnabled, isFalse);

        // Picker failure surfaces warning without touching backup settings.
        await cubit.pickRestoreFile();
        expect(
          cubit.state.restoreWarningMessage,
          'Не удалось открыть диалог выбора файла. Введите путь вручную.',
        );

        // Empty restore path fails validation without proceeding.
        expect(cubit.validateRestorePathForConfirmation(), isNull);
        expect(cubit.state.restoreFileError, 'Укажите файл резервной копии');

        // Successful file pick + validation + confirmRestore.
        when(
          () => filePicker.pickBackupFile(
            initialDirectory: any(named: 'initialDirectory'),
          ),
        ).thenAnswer((_) async => const Right('/backups/desks-backup.db'));
        await cubit.pickRestoreFile();
        expect(cubit.state.restoreFilePath, '/backups/desks-backup.db');
        expect(
          cubit.validateRestorePathForConfirmation(),
          '/backups/desks-backup.db',
        );

        final outcome = await cubit.confirmRestore();
        expect(
          outcome,
          const Right<BackupFailure, RestoreResult>(expectedResult),
        );
        expect(
          cubit.state.restoreInfoMessage,
          'База данных восстановлена из резервной копии: desks-backup.db',
        );
      },
    );
  });
}
