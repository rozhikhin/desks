import 'dart:async';

import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/i_backup_executor.dart';
import 'package:desks/features/settings/domain/i_backup_restorer.dart';
import 'package:desks/features/settings/domain/i_backup_settings_repository.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockSettingsRepository extends Mock
    implements IBackupSettingsRepository;

final class _MockBackupExecutor extends Mock implements IBackupExecutor;

final class _MockBackupRestorer extends Mock implements IBackupRestorer;

void main() {
  setUpAll(() {
    registerFallbackValue(BackupSettings.defaults);
    registerFallbackValue(BackupDirectoryPath.fromTrustedString('/tmp'));
    registerFallbackValue(BackupFilePath.fromTrustedString('/tmp/backup.db'));
    registerFallbackValue(RetentionDays.fromTrustedInt(30));
  });

  late _MockSettingsRepository repository;
  late _MockBackupExecutor executor;
  late _MockBackupRestorer restorer;
  late BackupService service;

  setUp(() {
    repository = _MockSettingsRepository();
    executor = _MockBackupExecutor();
    restorer = _MockBackupRestorer();
    service = BackupService(
      settingsRepository: repository,
      executor: executor,
      restorer: restorer,
    );
  });

  tearDown(() async {
    await service.dispose();
  });

  group('openspec/specs/settings/spec.md — BackupService', () {
    test('Requirement: Валидация параметров — rejects empty/invalid path and '
        'invalid retention days when enabled', () async {
      expect(
        await service.saveSettings(
          isEnabled: true,
          directoryPath: '   ',
          backupOnStartup: false,
          retentionDaysInput: '30',
        ),
        const Left<BackupFailure, BackupSettings>(
          BackupFailure.emptyDirectoryPath(),
        ),
      );
      expect(
        await service.saveSettings(
          isEnabled: true,
          directoryPath: 'relative/path',
          backupOnStartup: false,
          retentionDaysInput: '30',
        ),
        const Left<BackupFailure, BackupSettings>(
          BackupFailure.invalidDirectoryPath(),
        ),
      );
      expect(
        await service.saveSettings(
          isEnabled: true,
          directoryPath: '/tmp/backups',
          backupOnStartup: false,
          retentionDaysInput: '0',
        ),
        const Left<BackupFailure, BackupSettings>(
          BackupFailure.invalidRetentionDays(),
        ),
      );
      verifyNever(() => repository.save(any()));
    });

    test('Scenario: Отключение резервного копирования сохраняет прежние '
        'настройки и блокирует ручное и стартовое копирование', () async {
      const disabledWithSavedValues = BackupSettings(
        directoryPath: '/backups/desks',
        backupOnStartup: true,
        retentionDays: 14,
      );
      when(() => repository.save(disabledWithSavedValues))
          .thenAnswer((_) async => const Right(unit));
      when(() => repository.load())
          .thenAnswer((_) async => const Right(disabledWithSavedValues));

      final saved = await service.saveSettings(
        isEnabled: false,
        directoryPath: ' /backups/desks ',
        backupOnStartup: true,
        retentionDaysInput: '14',
      );
      expect(
        saved,
        const Right<BackupFailure, BackupSettings>(disabledWithSavedValues),
      );

      final manual = await service.runManualBackup();
      expect(
        manual,
        const Left<BackupFailure, BackupResult>(BackupFailure.backupDisabled()),
      );

      final startup = await service.runStartupBackupIfEnabled();
      expect(startup, const Right<BackupFailure, Option<BackupResult>>(None()));
      verifyNever(
        () => executor.executeBackup(
          directoryPath: any(named: 'directoryPath'),
          retentionDays: any(named: 'retentionDays'),
        ),
      );
    });

    test('Scenario: Режим по умолчанию (вручную) не запускает копирование '
        'при старте', () async {
      when(() => repository.load()).thenAnswer(
        (_) async => const Right(
          BackupSettings(isEnabled: true, directoryPath: '/backups/desks'),
        ),
      );

      final startup = await service.runStartupBackupIfEnabled();
      expect(startup, const Right<BackupFailure, Option<BackupResult>>(None()));
      expect(service.currentStatus, const BackupRunStatus.idle());
      verifyNever(
        () => executor.executeBackup(
          directoryPath: any(named: 'directoryPath'),
          retentionDays: any(named: 'retentionDays'),
        ),
      );
    });

    test('Scenario: Автоматическое резервное копирование после запуска '
        'приложения — runs executor and publishes statusStream', () async {
      final expectedResult = BackupResult(
        backupFilePath: '/backups/desks/desks-backup-20261212T180000Z.db',
        createdAtUtc: DateTime.utc(2026, 12, 12, 18),
        deletedExpiredCount: 2,
      );
      when(() => repository.load()).thenAnswer(
        (_) async => const Right(
          BackupSettings(
            isEnabled: true,
            directoryPath: '/backups/desks',
            backupOnStartup: true,
          ),
        ),
      );
      when(
        () => executor.executeBackup(
          directoryPath: BackupDirectoryPath('/backups/desks'),
          retentionDays: RetentionDays(30),
        ),
      ).thenAnswer((_) async => Right(expectedResult));

      final statuses = <BackupRunStatus>[];
      final sub = service.statusStream.listen(statuses.add);
      addTearDown(sub.cancel);

      final outcome = await service.runStartupBackupIfEnabled();
      await Future<void>.delayed(Duration.zero);
      expect(
        outcome,
        Right<BackupFailure, Option<BackupResult>>(some(expectedResult)),
      );
      expect(statuses, <BackupRunStatus>[
        const BackupRunStatus.running(trigger: BackupTrigger.startup),
        BackupRunStatus.succeeded(
          trigger: BackupTrigger.startup,
          result: expectedResult,
        ),
      ]);
    });

    test('Requirement: Выполнение резервного копирования — rejects concurrent '
        'manual backup with backupAlreadyInProgress', () async {
      final completer = Completer<Either<BackupFailure, BackupResult>>();
      when(() => repository.load()).thenAnswer(
        (_) async => const Right(
          BackupSettings(isEnabled: true, directoryPath: '/backups/desks'),
        ),
      );
      when(
        () => executor.executeBackup(
          directoryPath: any(named: 'directoryPath'),
          retentionDays: any(named: 'retentionDays'),
        ),
      ).thenAnswer((_) => completer.future);

      final firstFuture = service.runManualBackup();
      // Wait a microtask for first call to enter executing state.
      await Future<void>.delayed(Duration.zero);

      final second = await service.runManualBackup();
      expect(
        second,
        const Left<BackupFailure, BackupResult>(
          BackupFailure.backupAlreadyInProgress(),
        ),
      );

      final result = BackupResult(
        backupFilePath: '/backups/desks/desks-backup-20261212T180000Z.db',
        createdAtUtc: DateTime.utc(2026, 12, 12, 18),
        deletedExpiredCount: 0,
      );
      completer.complete(Right(result));
      expect(await firstFuture, Right<BackupFailure, BackupResult>(result));
    });

    test(
      'Requirement: Выполнение резервного копирования — prevents race between '
      'in-flight startup loadSettings() and manual backup, releasing lock '
      'cleanly',
      () async {
        final loadCompleter =
            Completer<Either<BackupFailure, BackupSettings>>();
        when(() => repository.load()).thenAnswer((_) => loadCompleter.future);

        final startupFuture = service.runStartupBackupIfEnabled();
        expect(service.isRunning, isTrue);

        // Even before loadSettings() resolves, manual backup must be rejected.
        final manualDuringStartup = await service.runManualBackup();
        expect(
          manualDuringStartup,
          const Left<BackupFailure, BackupResult>(
            BackupFailure.backupAlreadyInProgress(),
          ),
        );

        loadCompleter.complete(const Right(BackupSettings.defaults));
        expect(
          await startupFuture,
          const Right<BackupFailure, Option<BackupResult>>(None()),
        );
        expect(service.isRunning, isFalse);

        // Subsequent manual backup is no longer blocked by stale lock.
        when(() => repository.load())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        expect(
          await service.runManualBackup(),
          const Left<BackupFailure, BackupResult>(
            BackupFailure.backupDisabled(),
          ),
        );
      },
    );

    test(
      'Requirement: Восстановление базы данных — validates restore file path '
      'before calling IBackupRestorer',
      () async {
        expect(
          await service.restoreFromBackup('   '),
          const Left<BackupFailure, RestoreResult>(
            BackupFailure.emptyRestoreFilePath(),
          ),
        );
        expect(
          await service.restoreFromBackup('relative/backup.db'),
          const Left<BackupFailure, RestoreResult>(
            BackupFailure.invalidRestoreFilePath(),
          ),
        );
        verifyNever(
          () => restorer.restoreBackup(
            backupFilePath: any(named: 'backupFilePath'),
          ),
        );
      },
    );

    test('Requirement: Восстановление базы данных — succeeds and prevents '
        'concurrent backup/restore operations', () async {
      final restoreCompleter =
          Completer<Either<BackupFailure, RestoreResult>>();
      when(
        () => restorer.restoreBackup(
          backupFilePath: BackupFilePath('/tmp/backup.db'),
        ),
      ).thenAnswer((_) => restoreCompleter.future);

      final restoreFuture = service.restoreFromBackup('  /tmp/backup.db  ');
      expect(service.isRestoring, isTrue);

      // Concurrent restore and backup are both rejected with
      // restoreAlreadyInProgress.
      expect(
        await service.restoreFromBackup('/tmp/other.db'),
        const Left<BackupFailure, RestoreResult>(
          BackupFailure.restoreAlreadyInProgress(),
        ),
      );
      expect(
        await service.runManualBackup(),
        const Left<BackupFailure, BackupResult>(
          BackupFailure.restoreAlreadyInProgress(),
        ),
      );

      const expected = RestoreResult(
        sourceFilePath: '/tmp/backup.db',
        restoredSchemaVersion: 2,
        migrated: false,
        safetyBackupPath: '/data/app.db.pre-restore-20261213T100000Z',
      );
      restoreCompleter.complete(const Right(expected));
      expect(
        await restoreFuture,
        const Right<BackupFailure, RestoreResult>(expected),
      );
      expect(service.isRestoring, isFalse);

      // Also rejects restore while a backup is running.
      final backupCompleter = Completer<Either<BackupFailure, BackupResult>>();
      when(() => repository.load()).thenAnswer(
        (_) async => const Right(
          BackupSettings(isEnabled: true, directoryPath: '/backups'),
        ),
      );
      when(
        () => executor.executeBackup(
          directoryPath: any(named: 'directoryPath'),
          retentionDays: any(named: 'retentionDays'),
        ),
      ).thenAnswer((_) => backupCompleter.future);

      final backupFuture = service.runManualBackup();
      await Future<void>.delayed(Duration.zero);
      expect(
        await service.restoreFromBackup('/tmp/backup.db'),
        const Left<BackupFailure, RestoreResult>(
          BackupFailure.backupAlreadyInProgress(),
        ),
      );
      backupCompleter.complete(const Left(BackupFailure.backupFailed()));
      await backupFuture;
    });
  });
}
