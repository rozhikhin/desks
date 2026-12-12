import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_filename_policy.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_executor.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('openspec/specs/settings/spec.md — SqliteBackupExecutor', () {
    late Directory tempDir;
    late String dbPath;
    late Directory backupDir;

    setUp(() async {
      tempDir = Directory.systemTemp.createTempSync('backup_executor_test_');
      dbPath = path.join(tempDir.path, 'app.db');
      backupDir = Directory(path.join(tempDir.path, 'backups'));

      final database = AppDatabase(NativeDatabase(File(dbPath)));
      await database.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u1', 'alex@example.com', 'hash', 100)",
      );
      await database.settingsDao.saveBackupSettings(
        isEnabled: true,
        directoryPath: backupDir.path,
        backupOnStartup: false,
        retentionDays: 30,
      );
      await database.close();
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'Scenario: Успешное ручное резервное копирование — runs in Isolate.run, '
      'creates verified SQLite copy, creates missing dir, avoids collisions',
      () async {
        final now = DateTime.utc(2026, 12, 12, 18, 30, 45);
        final executor = SqliteBackupExecutor(
          dbPath: dbPath,
          policy: const BackupFilenamePolicy(),
          clock: () => now,
        );

        final first = await executor.executeBackup(
          directoryPath: BackupDirectoryPath(backupDir.path),
          retentionDays: RetentionDays(30),
        );
        expect(first.isRight(), isTrue);
        final firstResult = first.getOrElse((l) => fail('Unexpected: $l'));
        expect(
          path.basename(firstResult.backupFilePath),
          'desks-backup-20261212T183045Z.db',
        );
        expect(firstResult.deletedExpiredCount, 0);
        expect(firstResult.failedDeleteCount, 0);
        expect(
          backupDir.listSync().where((e) => e.path.endsWith('.tmp')).toList(),
          isEmpty,
        );
        if (Platform.isLinux) {
          expect(
            FileStat.statSync(firstResult.backupFilePath).mode & 0x1ff,
            0x180,
            reason: 'Backup file should have mode 0600 on POSIX filesystems',
          );
          expect(
            FileStat.statSync(backupDir.path).mode & 0x1ff,
            0x1c0,
            reason: 'Newly created backup directory should have mode 0700',
          );
        }

        // Verify backed up SQLite file passes quick_check and preserves data.
        final checkDb = sqlite3.open(
          firstResult.backupFilePath,
          mode: OpenMode.readOnly,
        );
        try {
          expect(
            checkDb.select('PRAGMA quick_check;').single.values.single,
            'ok',
          );
          final emails = checkDb.select('SELECT email FROM users;');
          expect(emails.single['email'], 'alex@example.com');
        } finally {
          checkDb.close();
        }

        // Second backup in the same second gets collision suffix `-1`.
        final second = await executor.executeBackup(
          directoryPath: BackupDirectoryPath(backupDir.path),
          retentionDays: RetentionDays(30),
        );
        final secondResult = second.getOrElse((l) => fail('Unexpected: $l'));
        expect(
          path.basename(secondResult.backupFilePath),
          'desks-backup-20261212T183045Z-1.db',
        );
      },
    );

    test('Scenario: Удаление копий старше срока хранения — prunes expired '
        'backups after success while preserving fresh, other-prefix, and '
        'unrelated files', () async {
      backupDir.createSync(recursive: true);
      final now = DateTime.utc(2026, 12, 31, 12);
      const policy = BackupFilenamePolicy();
      const devPolicy = BackupFilenamePolicy(
        prefix: BackupFilenamePolicy.devPrefix,
      );

      final expiredFile = File(
        path.join(
          backupDir.path,
          policy.formatFilename(now.subtract(const Duration(days: 31))),
        ),
      )..writeAsStringSync('old');
      final freshFile = File(
        path.join(
          backupDir.path,
          policy.formatFilename(now.subtract(const Duration(days: 29))),
        ),
      )..writeAsStringSync('fresh');
      final devOldFile = File(
        path.join(
          backupDir.path,
          devPolicy.formatFilename(now.subtract(const Duration(days: 90))),
        ),
      )..writeAsStringSync('dev-old');
      final unrelatedFile = File(path.join(backupDir.path, 'notes.txt'))
        ..writeAsStringSync('keep');

      final executor = SqliteBackupExecutor(
        dbPath: dbPath,
        policy: policy,
        clock: () => now,
      );

      final resultEither = await executor.executeBackup(
        directoryPath: BackupDirectoryPath(backupDir.path),
        retentionDays: RetentionDays(30),
      );
      final result = resultEither.getOrElse((l) => fail('Unexpected: $l'));

      expect(result.deletedExpiredCount, 1);
      expect(result.failedDeleteCount, 0);
      expect(File(result.backupFilePath).existsSync(), isTrue);
      expect(expiredFile.existsSync(), isFalse);
      expect(freshFile.existsSync(), isTrue);
      expect(devOldFile.existsSync(), isTrue);
      expect(unrelatedFile.existsSync(), isTrue);
    });

    test('Scenario: Сбой создания новой копии не удаляет старые копии '
        'и очищает .tmp', () async {
      backupDir.createSync(recursive: true);
      final now = DateTime.utc(2026, 12, 31, 12);
      const policy = BackupFilenamePolicy();
      final expiredFile = File(
        path.join(
          backupDir.path,
          policy.formatFilename(now.subtract(const Duration(days: 45))),
        ),
      )..writeAsStringSync('old-keep-on-failure');

      final logFile = File(path.join(tempDir.path, 'desks.log'));
      final executor = SqliteBackupExecutor(
        dbPath: dbPath,
        policy: policy,
        clock: () => now,
        logger: AppLogger(logFile: logFile),
        backupAction: (_, _) async {
          throw Exception('simulated disk full');
        },
      );

      final result = await executor.executeBackup(
        directoryPath: BackupDirectoryPath(backupDir.path),
        retentionDays: RetentionDays(30),
      );

      expect(result.isLeft(), isTrue);
      expect(result.getLeft().toNullable(), const BackupFailure.backupFailed());
      expect(expiredFile.existsSync(), isTrue);
      expect(
        backupDir.listSync().where((e) => e.path.endsWith('.tmp')).toList(),
        isEmpty,
      );
      expect(logFile.readAsStringSync(), contains('Database backup failed'));
    });

    test(
      'returns directoryNotAccessible when target path is a regular file',
      () async {
        final regularFile = File(path.join(tempDir.path, 'not_a_dir'))
          ..writeAsStringSync('file');
        final executor = SqliteBackupExecutor(dbPath: dbPath);

        final result = await executor.executeBackup(
          directoryPath: BackupDirectoryPath(regularFile.path),
          retentionDays: RetentionDays(30),
        );

        expect(
          result.getLeft().toNullable(),
          const BackupFailure.directoryNotAccessible(),
        );
      },
    );

    test(
      'works while AppDatabase is actively open (concurrent reader)',
      () async {
        final liveDb = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(liveDb.close);
        await liveDb.customSelect('SELECT 1').get();

        final executor = SqliteBackupExecutor(
          dbPath: dbPath,
          policy: const BackupFilenamePolicy(),
          clock: () => DateTime.utc(2026, 12, 12, 20),
        );

        final result = await executor.executeBackup(
          directoryPath: BackupDirectoryPath(backupDir.path),
          retentionDays: RetentionDays(30),
        );
        expect(result.isRight(), isTrue);
      },
    );

    test(
      'Requirement: Выполнение резервного копирования — preserves existing '
      'directory permissions while restricting backup file to 0600',
      () async {
        backupDir.createSync(recursive: true);
        if (Platform.isLinux) {
          final chmod = Process.runSync('chmod', <String>[
            '755',
            backupDir.path,
          ]);
          expect(chmod.exitCode, 0);
        }

        final executor = SqliteBackupExecutor(
          dbPath: dbPath,
          policy: const BackupFilenamePolicy(),
          clock: () => DateTime.utc(2026, 12, 12, 21),
        );

        final outcome = await executor.executeBackup(
          directoryPath: BackupDirectoryPath(backupDir.path),
          retentionDays: RetentionDays(30),
        );
        final result = outcome.getOrElse((l) => fail('Unexpected: $l'));
        if (Platform.isLinux) {
          expect(
            FileStat.statSync(backupDir.path).mode & 0x1ff,
            0x1ed,
            reason: 'Existing directory mode 0755 must not be altered',
          );
          expect(
            FileStat.statSync(result.backupFilePath).mode & 0x1ff,
            0x180,
            reason: 'Backup file must still be restricted to 0600',
          );
        }
      },
    );
  });
}
