import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_restorer.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('openspec/specs/settings/spec.md — SqliteBackupRestorer', () {
    late Directory tempDir;
    late String dbPath;
    late String backupDir;

    setUp(() async {
      tempDir = Directory.systemTemp.createTempSync('backup_restorer_test_');
      dbPath = path.join(tempDir.path, 'app.db');
      backupDir = path.join(tempDir.path, 'backups');
      Directory(backupDir).createSync(recursive: true);

      // Seed current active v3 database with 'current@example.com'
      final currentDb = AppDatabase(NativeDatabase(File(dbPath)));
      await currentDb.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u-cur', 'current@example.com', 'hash', 100)",
      );
      await currentDb.customStatement(
        'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
        "VALUES ('b-cur', 'u-cur', 'Текущая доска', '#0079BF', 100)",
      );
      await currentDb.close();
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Future<String> createValidV6Backup(
      String filename, {
      bool showTodayBoard = false,
      bool withChecklist = false,
    }) async {
      final backupPath = path.join(backupDir, filename);
      final backupDb = AppDatabase(NativeDatabase(File(backupPath)));
      await backupDb.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u-bak', 'backup@example.com', 'hash', 200)",
      );
      await backupDb.customStatement(
        'INSERT INTO boards '
        '(id, owner_id, title, color_hex, position, created_at) '
        "VALUES ('b-bak', 'u-bak', 'Восстановленная доска', '#519839', "
        '1024.0, 200)',
      );
      if (withChecklist) {
        await backupDb.customStatement(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l-bak', 'b-bak', 'В работе', 1024.0)",
        );
        await backupDb.customStatement(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, created_at) '
          "VALUES ('c-bak', 'l-bak', 'Задача v6', '', 1024.0, 210)",
        );
        await backupDb.customStatement(
          'INSERT INTO card_checklist_items '
          '(id, card_id, title, is_completed, position) '
          "VALUES ('i-bak', 'c-bak', 'Проверить чек-лист', 1, 1024.0)",
        );
      }
      await backupDb.settingsDao.saveShowTodayBoard(
        userId: 'u-bak',
        showTodayBoard: showTodayBoard,
      );
      await backupDb.close();
      return backupPath;
    }

    String createValidV5Backup(String filename) {
      final backupPath = path.join(backupDir, filename);
      sqlite3.open(backupPath)
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute('PRAGMA user_version = 5;')
        ..execute(
          'CREATE TABLE users ( '
          'id TEXT PRIMARY KEY, '
          'email TEXT NOT NULL UNIQUE COLLATE NOCASE, '
          'password_hash TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE boards ( '
          'id TEXT PRIMARY KEY, '
          'owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'color_hex TEXT NOT NULL, '
          'position REAL NOT NULL DEFAULT 1024.0, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE INDEX idx_boards_owner_pos '
          'ON boards(owner_id, position, id);',
        )
        ..execute(
          'CREATE TABLE board_lists ( '
          'id TEXT PRIMARY KEY, '
          'board_id TEXT NOT NULL REFERENCES boards(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'position REAL NOT NULL, '
          'color_hex TEXT);',
        )
        ..execute(
          'CREATE TABLE cards ( '
          'id TEXT PRIMARY KEY, '
          'list_id TEXT NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          "description TEXT NOT NULL DEFAULT '', "
          'position REAL NOT NULL, '
          'color_hex TEXT, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE backup_settings ( '
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'is_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)), '
          "directory_path TEXT NOT NULL DEFAULT '', "
          'backup_on_startup INTEGER NOT NULL DEFAULT 0 '
          'CHECK (backup_on_startup IN (0, 1)), '
          'retention_days INTEGER NOT NULL DEFAULT 30 '
          'CHECK (retention_days >= 1 AND retention_days <= 3650));',
        )
        ..execute(
          'CREATE TABLE user_settings ( '
          'user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, '
          'show_today_board INTEGER NOT NULL DEFAULT 0 '
          'CHECK (show_today_board IN (0, 1)));',
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u-v5', 'v5@example.com', 'hash', 50);",
        )
        ..execute(
          'INSERT INTO boards '
          '(id, owner_id, title, color_hex, position, created_at) '
          "VALUES ('b-v5', 'u-v5', 'Доска v5', '#519839', 1024.0, 200);",
        )
        ..execute(
          'INSERT INTO user_settings (user_id, show_today_board) '
          "VALUES ('u-v5', 1);",
        )
        ..close();
      return backupPath;
    }

    String createValidV4Backup(String filename) {
      final backupPath = path.join(backupDir, filename);
      sqlite3.open(backupPath)
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute('PRAGMA user_version = 4;')
        ..execute(
          'CREATE TABLE users ( '
          'id TEXT PRIMARY KEY, '
          'email TEXT NOT NULL UNIQUE COLLATE NOCASE, '
          'password_hash TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE boards ( '
          'id TEXT PRIMARY KEY, '
          'owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'color_hex TEXT NOT NULL, '
          'position REAL NOT NULL DEFAULT 1024.0, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE INDEX idx_boards_owner_pos '
          'ON boards(owner_id, position, id);',
        )
        ..execute(
          'CREATE TABLE board_lists ( '
          'id TEXT PRIMARY KEY, '
          'board_id TEXT NOT NULL REFERENCES boards(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'position REAL NOT NULL, '
          'color_hex TEXT);',
        )
        ..execute(
          'CREATE TABLE cards ( '
          'id TEXT PRIMARY KEY, '
          'list_id TEXT NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          "description TEXT NOT NULL DEFAULT '', "
          'position REAL NOT NULL, '
          'color_hex TEXT, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE backup_settings ( '
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'is_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)), '
          "directory_path TEXT NOT NULL DEFAULT '', "
          'backup_on_startup INTEGER NOT NULL DEFAULT 0 '
          'CHECK (backup_on_startup IN (0, 1)), '
          'retention_days INTEGER NOT NULL DEFAULT 30 '
          'CHECK (retention_days >= 1 AND retention_days <= 3650));',
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u-v4', 'v4@example.com', 'hash', 50);",
        )
        ..execute(
          'INSERT INTO boards '
          '(id, owner_id, title, color_hex, position, created_at) '
          "VALUES ('b-v4', 'u-v4', 'Доска v4', '#519839', 1024.0, 200);",
        )
        ..close();
      return backupPath;
    }

    String createValidV3Backup(String filename) {
      final backupPath = path.join(backupDir, filename);
      sqlite3.open(backupPath)
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute('PRAGMA user_version = 3;')
        ..execute(
          'CREATE TABLE users ( '
          'id TEXT PRIMARY KEY, '
          'email TEXT NOT NULL UNIQUE COLLATE NOCASE, '
          'password_hash TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE boards ( '
          'id TEXT PRIMARY KEY, '
          'owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'color_hex TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE board_lists ( '
          'id TEXT PRIMARY KEY, '
          'board_id TEXT NOT NULL REFERENCES boards(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'position REAL NOT NULL, '
          'color_hex TEXT);',
        )
        ..execute(
          'CREATE TABLE cards ( '
          'id TEXT PRIMARY KEY, '
          'list_id TEXT NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          "description TEXT NOT NULL DEFAULT '', "
          'position REAL NOT NULL, '
          'color_hex TEXT, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE backup_settings ( '
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'is_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)), '
          "directory_path TEXT NOT NULL DEFAULT '', "
          'backup_on_startup INTEGER NOT NULL DEFAULT 0 '
          'CHECK (backup_on_startup IN (0, 1)), '
          'retention_days INTEGER NOT NULL DEFAULT 30 '
          'CHECK (retention_days >= 1 AND retention_days <= 3650));',
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u-v3', 'v3@example.com', 'hash', 50);",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-v3-old', 'u-v3', 'Старая v3', '#D29034', 100);",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-v3-new', 'u-v3', 'Новая v3', '#0079BF', 200);",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position, color_hex) '
          "VALUES ('l-v3', 'b-v3-new', 'Колонка v3', 1024.0, '#519839');",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, color_hex, created_at) '
          "VALUES ('c-v3', 'l-v3', 'Карточка v3', 'Текст', 1024.0, "
          "'#B04632', 60);",
        )
        ..close();
      return backupPath;
    }

    String createValidV2Backup(String filename) {
      final backupPath = path.join(backupDir, filename);
      sqlite3.open(backupPath)
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute('PRAGMA user_version = 2;')
        ..execute(
          'CREATE TABLE users ( '
          'id TEXT PRIMARY KEY, '
          'email TEXT NOT NULL UNIQUE COLLATE NOCASE, '
          'password_hash TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE boards ( '
          'id TEXT PRIMARY KEY, '
          'owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'color_hex TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE board_lists ( '
          'id TEXT PRIMARY KEY, '
          'board_id TEXT NOT NULL REFERENCES boards(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'position REAL NOT NULL);',
        )
        ..execute(
          'CREATE TABLE cards ( '
          'id TEXT PRIMARY KEY, '
          'list_id TEXT NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          "description TEXT NOT NULL DEFAULT '', "
          'position REAL NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE backup_settings ( '
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'is_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)), '
          "directory_path TEXT NOT NULL DEFAULT '', "
          'backup_on_startup INTEGER NOT NULL DEFAULT 0 '
          'CHECK (backup_on_startup IN (0, 1)), '
          'retention_days INTEGER NOT NULL DEFAULT 30 '
          'CHECK (retention_days >= 1 AND retention_days <= 3650));',
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u-v2', 'v2@example.com', 'hash', 50);",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-v2', 'u-v2', 'Доска v2', '#D29034', 50);",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l-v2', 'b-v2', 'Колонка v2', 1024.0);",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, created_at) '
          "VALUES ('c-v2', 'l-v2', 'Карточка v2', 'Текст', 1024.0, 60);",
        )
        ..close();
      return backupPath;
    }

    String createValidV1Backup(String filename) {
      final backupPath = path.join(backupDir, filename);
      sqlite3.open(backupPath)
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute('PRAGMA user_version = 1;')
        ..execute(
          'CREATE TABLE users ( '
          'id TEXT PRIMARY KEY, '
          'email TEXT NOT NULL UNIQUE COLLATE NOCASE, '
          'password_hash TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE boards ( '
          'id TEXT PRIMARY KEY, '
          'owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'color_hex TEXT NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'CREATE TABLE board_lists ( '
          'id TEXT PRIMARY KEY, '
          'board_id TEXT NOT NULL REFERENCES boards(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          'position REAL NOT NULL);',
        )
        ..execute(
          'CREATE TABLE cards ( '
          'id TEXT PRIMARY KEY, '
          'list_id TEXT NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE, '
          'title TEXT NOT NULL, '
          "description TEXT NOT NULL DEFAULT '', "
          'position REAL NOT NULL, '
          'created_at INTEGER NOT NULL);',
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u-v1', 'v1@example.com', 'hash', 50);",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-v1', 'u-v1', 'Доска v1', '#D29034', 50);",
        )
        ..close();
      return backupPath;
    }

    test('Scenario: Успешное восстановление из резервной копии текущей версии '
        '(v6) с сохранением защитной копии — replaces app.db, keeps backup '
        'untouched, writes 0600 safety copy, removes sidecars & tmp', () async {
      final backupPath = await createValidV6Backup(
        'valid_v6.db',
        showTodayBoard: true,
        withChecklist: true,
      );
      final backupBytesBefore = File(backupPath).readAsBytesSync();

      // Seed stale sidecars and migration marker to verify cleanup.
      File('$dbPath-wal').writeAsStringSync('stale-wal');
      File('$dbPath-shm').writeAsStringSync('stale-shm');
      File('$dbPath.migration-in-progress-v1').writeAsStringSync('stale');

      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 10, 20, 30),
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

      expect(result.sourceFilePath, backupPath);
      expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
      expect(result.migrated, isFalse);
      expect(result.safetyBackupPath, '$dbPath.pre-restore-20261213T102030Z');

      // Source backup file must remain untouched.
      expect(File(backupPath).readAsBytesSync(), backupBytesBefore);

      // Sidecars, markers, and temp files must be cleaned up.
      expect(File('$dbPath-wal').existsSync(), isFalse);
      expect(File('$dbPath-shm').existsSync(), isFalse);
      expect(File('$dbPath.migration-in-progress-v1').existsSync(), isFalse);
      expect(tempDir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);

      // Restored app.db contains v6 backup data, user_settings, and checklist.
      final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(restoredDb.close);
      final users = await restoredDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'backup@example.com');
      final prefs = await restoredDb.settingsDao.loadUserSettings('u-bak');
      expect(prefs?.showTodayBoard, isTrue);
      final items = await restoredDb.kanbanDao.findChecklistItemsByCard(
        'c-bak',
      );
      expect(items, hasLength(1));
      expect(items.single.title, 'Проверить чек-лист');
      expect(items.single.isCompleted, isTrue);

      // Safety backup contains previous active database data with mode 0600.
      final safetyPath = result.safetyBackupPath!;
      expect(File(safetyPath).existsSync(), isTrue);
      if (Platform.isLinux) {
        expect(FileStat.statSync(safetyPath).mode & 0x1ff, 0x180);
        expect(FileStat.statSync(dbPath).mode & 0x1ff, 0x180);
      }
      final safetyHandle = sqlite3.open(safetyPath, mode: OpenMode.readOnly);
      addTearDown(safetyHandle.close);
      expect(
        safetyHandle.select('SELECT email FROM users;').single['email'],
        'current@example.com',
      );
    });

    test('Scenario: Успешное восстановление из резервной копии схемы v1 с '
        'автоматической миграцией v1 → v5', () async {
      final v1Path = createValidV1Backup('backup_v1.db');
      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 11),
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(v1Path),
      );
      final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

      expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
      expect(result.migrated, isTrue);

      // Original v1 backup stays untouched at user_version 1.
      final v1Check = sqlite3.open(v1Path, mode: OpenMode.readOnly);
      addTearDown(v1Check.close);
      expect(v1Check.select('PRAGMA user_version;').single.values.single, 1);

      // Restored app.db is migrated to v3 with v1 user & board intact.
      final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(restoredDb.close);
      final users = await restoredDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'v1@example.com');
      final settings = await restoredDb.settingsDao.loadBackupSettings();
      expect(settings, isNull);
    });

    test('Scenario: Успешное восстановление из резервной копии схемы v2 с '
        'автоматической миграцией v2 → v5', () async {
      final v2Path = createValidV2Backup('backup_v2.db');
      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 11, 30),
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(v2Path),
      );
      final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

      expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
      expect(result.migrated, isTrue);

      // Original v2 backup stays untouched at user_version 2.
      final v2Check = sqlite3.open(v2Path, mode: OpenMode.readOnly);
      addTearDown(v2Check.close);
      expect(v2Check.select('PRAGMA user_version;').single.values.single, 2);

      // Restored app.db is migrated to v3 with nullable color_hex columns.
      final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(restoredDb.close);
      final users = await restoredDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'v2@example.com');
      final lists = await restoredDb
          .customSelect('SELECT title, color_hex FROM board_lists;')
          .get();
      expect(lists.single.read<String>('title'), 'Колонка v2');
      expect(lists.single.readNullable<String>('color_hex'), isNull);
      final cards = await restoredDb
          .customSelect('SELECT title, color_hex FROM cards;')
          .get();
      expect(cards.single.read<String>('title'), 'Карточка v2');
      expect(cards.single.readNullable<String>('color_hex'), isNull);
    });

    test(
      'Scenario: Успешное восстановление из резервной копии схемы v3 с '
      'автоматической миграцией v3 → v5 и простановкой boards.position',
      () async {
        final v3Path = createValidV3Backup('backup_v3.db');
        final restorer = SqliteBackupRestorer(
          dbPath: dbPath,
          clock: () => DateTime.utc(2026, 12, 13, 11, 45),
        );

        final outcome = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(v3Path),
        );
        final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

        expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
        expect(result.migrated, isTrue);

        // Original v3 backup stays untouched at user_version 3.
        final v3Check = sqlite3.open(v3Path, mode: OpenMode.readOnly);
        addTearDown(v3Check.close);
        expect(v3Check.select('PRAGMA user_version;').single.values.single, 3);

        // Restored app.db is migrated to v4 with boards.position backfilled.
        final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(restoredDb.close);
        final boards = await restoredDb
            .customSelect(
              'SELECT id, position FROM boards ORDER BY position ASC, id ASC;',
            )
            .get();
        expect(
          [for (final r in boards) r.read<String>('id')],
          ['b-v3-new', 'b-v3-old'],
        );
        expect(
          [for (final r in boards) r.read<double>('position')],
          [1024.0, 2048.0],
        );
      },
    );

    test('Scenario: Успешное восстановление из резервной копии схемы v4 с '
        'автоматической миграцией v4 → v5 и созданием user_settings', () async {
      final v4Path = createValidV4Backup('backup_v4.db');
      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 11, 50),
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(v4Path),
      );
      final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

      expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
      expect(result.migrated, isTrue);

      final v4Check = sqlite3.open(v4Path, mode: OpenMode.readOnly);
      addTearDown(v4Check.close);
      expect(v4Check.select('PRAGMA user_version;').single.values.single, 4);

      final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(restoredDb.close);
      expect(await restoredDb.settingsDao.loadUserSettings('u-v4'), isNull);
      final boards = await restoredDb.kanbanDao.findBoardsByOwner('u-v4');
      expect(boards.single.title, 'Доска v4');
    });

    test(
      'Scenario: Успешное восстановление из резервной копии схемы v5 с '
      'автоматической миграцией v5 → v6 и созданием card_checklist_items',
      () async {
        final v5Path = createValidV5Backup('backup_v5.db');
        final restorer = SqliteBackupRestorer(
          dbPath: dbPath,
          clock: () => DateTime.utc(2026, 12, 13, 11, 55),
        );

        final outcome = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(v5Path),
        );
        final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

        expect(result.restoredSchemaVersion, AppDatabase.latestSchemaVersion);
        expect(result.migrated, isTrue);

        final v5Check = sqlite3.open(v5Path, mode: OpenMode.readOnly);
        addTearDown(v5Check.close);
        expect(v5Check.select('PRAGMA user_version;').single.values.single, 5);

        final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(restoredDb.close);
        final prefs = await restoredDb.settingsDao.loadUserSettings('u-v5');
        expect(prefs?.showTodayBoard, isTrue);
        final boards = await restoredDb.kanbanDao.findBoardsByOwner('u-v5');
        expect(boards.single.title, 'Доска v5');
        expect(
          await restoredDb.kanbanDao.findChecklistItemsByBoard('b-v5'),
          isEmpty,
        );
      },
    );

    test('rejects v6 backup missing card_checklist_items table', () async {
      final brokenV6Path = createValidV5Backup('broken_v6.db');
      sqlite3.open(brokenV6Path)
        ..execute('PRAGMA user_version = 6;')
        ..close();

      final restorer = SqliteBackupRestorer(dbPath: dbPath);
      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(brokenV6Path),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );
    });

    test('rejects v5 backup missing user_settings table', () async {
      final brokenV5Path = createValidV4Backup('broken_v5.db');
      sqlite3.open(brokenV5Path)
        ..execute('PRAGMA user_version = 5;')
        ..close();

      final restorer = SqliteBackupRestorer(dbPath: dbPath);
      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(brokenV5Path),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );
    });

    test('rejects v4 backup missing boards.position column', () async {
      final brokenV4Path = createValidV3Backup('broken_v4.db');
      sqlite3.open(brokenV4Path)
        ..execute('PRAGMA user_version = 4;')
        ..close();

      final restorer = SqliteBackupRestorer(dbPath: dbPath);
      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(brokenV4Path),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );
    });

    test(
      'aborts cleanly without modifying app.db when v1 -> v2 migration fails',
      () async {
        final v1Path = createValidV1Backup('backup_v1_fail.db');
        final restorer = SqliteBackupRestorer(
          dbPath: dbPath,
          migrateStagedDatabase: (_) async {
            throw StateError('simulated migration crash');
          },
        );

        final outcome = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(v1Path),
        );
        expect(
          outcome.getLeft().toNullable(),
          const BackupFailure.restoreFailed(),
        );
        expect(
          tempDir.listSync().where((e) => e.path.endsWith('.tmp')),
          isEmpty,
        );

        final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(activeDb.close);
        final users = await activeDb
            .customSelect('SELECT email FROM users;')
            .get();
        expect(users.single.read<String>('email'), 'current@example.com');
      },
    );

    test(
      'Scenario: Попытка восстановления из активного файла app.db отклоняется '
      '(direct and symlink)',
      () async {
        final restorer = SqliteBackupRestorer(dbPath: dbPath);

        final direct = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(dbPath),
        );
        expect(
          direct.getLeft().toNullable(),
          const BackupFailure.cannotRestoreFromActiveDatabase(),
        );

        final nonNormalized = await restorer.restoreBackup(
          backupFilePath: BackupFilePath('${tempDir.path}/./app.db'),
        );
        expect(
          nonNormalized.getLeft().toNullable(),
          const BackupFailure.cannotRestoreFromActiveDatabase(),
        );

        if (Platform.isLinux) {
          final linkPath = path.join(tempDir.path, 'app_link.db');
          Link(linkPath).createSync(dbPath);
          final viaSymlink = await restorer.restoreBackup(
            backupFilePath: BackupFilePath(linkPath),
          );
          expect(
            viaSymlink.getLeft().toNullable(),
            const BackupFailure.cannotRestoreFromActiveDatabase(),
          );

          final hardlinkPath = path.join(tempDir.path, 'app_hardlink.db');
          final lnResult = Process.runSync('ln', <String>[
            dbPath,
            hardlinkPath,
          ]);
          expect(lnResult.exitCode, 0);
          final viaHardlink = await restorer.restoreBackup(
            backupFilePath: BackupFilePath(hardlinkPath),
          );
          expect(
            viaHardlink.getLeft().toNullable(),
            const BackupFailure.cannotRestoreFromActiveDatabase(),
          );
        }
      },
    );

    test('Scenario: Отклонение несуществующего, повреждённого или стороннего '
        'файла без изменения текущей БД', () async {
      final restorer = SqliteBackupRestorer(dbPath: dbPath);

      // Missing file -> restoreFileNotFound
      final missing = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(path.join(backupDir, 'missing.db')),
      );
      expect(
        missing.getLeft().toNullable(),
        const BackupFailure.restoreFileNotFound(),
      );

      // Directory instead of regular file -> restoreFileNotAccessible
      final dirOutcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupDir),
      );
      expect(
        dirOutcome.getLeft().toNullable(),
        const BackupFailure.restoreFileNotAccessible(),
      );

      // 0-byte empty file -> invalidBackupFile
      final emptyFile = File(path.join(backupDir, 'empty.db'))
        ..writeAsBytesSync(<int>[]);
      expect(
        (await restorer.restoreBackup(
          backupFilePath: BackupFilePath(emptyFile.path),
        )).getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      // Non-SQLite text file -> invalidBackupFile
      final textFile = File(path.join(backupDir, 'notes.db'))
        ..writeAsStringSync('not a sqlite database');
      expect(
        (await restorer.restoreBackup(
          backupFilePath: BackupFilePath(textFile.path),
        )).getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      // Foreign SQLite DB with user_version = 2 -> invalidBackupFile
      final foreignDbPath = path.join(backupDir, 'foreign.db');
      sqlite3.open(foreignDbPath)
        ..execute('PRAGMA user_version = 2;')
        ..execute('CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT);')
        ..close();
      expect(
        (await restorer.restoreBackup(
          backupFilePath: BackupFilePath(foreignDbPath),
        )).getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      // SQLite DB with user_version = 0 -> invalidBackupFile
      final zeroVersionPath = path.join(backupDir, 'v0.db');
      sqlite3.open(zeroVersionPath)
        ..execute('CREATE TABLE users (id TEXT);')
        ..close();
      expect(
        (await restorer.restoreBackup(
          backupFilePath: BackupFilePath(zeroVersionPath),
        )).getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      // SQLite DB with foreign key violation -> invalidBackupFile
      final fkBrokenPath = await createValidV6Backup('fk_broken.db');
      sqlite3.open(fkBrokenPath)
        ..execute('PRAGMA foreign_keys = OFF;')
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('orphan', 'missing-user', 'Orphan', '#0079BF', 1);",
        )
        ..close();
      expect(
        (await restorer.restoreBackup(
          backupFilePath: BackupFilePath(fkBrokenPath),
        )).getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      // Active database stayed completely untouched.
      final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(activeDb.close);
      final users = await activeDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'current@example.com');
    });

    test(
      'Scenario: Отклонение резервной копии от более новой версии схемы',
      () async {
        final newerPath = await createValidV6Backup('newer_v99.db');
        sqlite3.open(newerPath)
          ..execute('PRAGMA user_version = 99;')
          ..close();

        final restorer = SqliteBackupRestorer(dbPath: dbPath);
        final outcome = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(newerPath),
        );
        expect(
          outcome.getLeft().toNullable(),
          const BackupFailure.unsupportedBackupSchemaVersion(),
        );
      },
    );

    test(
      'Scenario: Восстановление поверх повреждённой или пустой (0 байт) app.db '
      'сохраняет побайтовую защитную копию и восстанавливает данные',
      () async {
        final backupPath = await createValidV6Backup('recovery_v6.db');
        File(dbPath).writeAsBytesSync(<int>[1, 2, 3, 4, 5, 6]);

        final restorer = SqliteBackupRestorer(
          dbPath: dbPath,
          clock: () => DateTime.utc(2026, 12, 13, 12),
        );
        final outcome = await restorer.restoreBackup(
          backupFilePath: BackupFilePath(backupPath),
        );
        final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));

        expect(File(result.safetyBackupPath!).readAsBytesSync(), <int>[
          1,
          2,
          3,
          4,
          5,
          6,
        ]);

        final restoredDb = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(restoredDb.close);
        final users = await restoredDb
            .customSelect('SELECT email FROM users;')
            .get();
        expect(users.single.read<String>('email'), 'backup@example.com');
      },
    );

    test('rolls back app.db from safety backup when swapAndReload fails after '
        'swapOnDisk', () async {
      final backupPath = await createValidV6Backup('rollback_target.db');
      final logFile = File(path.join(tempDir.path, 'desks.log'));
      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        logger: AppLogger(logFile: logFile),
        swapAndReload:
            ({
              required dbPath,
              required restoredFileName,
              required swapOnDisk,
              required rollbackOnDisk,
            }) async {
              swapOnDisk();
              // Simulate post-swap error and rollback.
              rollbackOnDisk();
              return false;
            },
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.restoreFailed(),
      );
      expect(tempDir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);

      final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(activeDb.close);
      final users = await activeDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'current@example.com');
    });

    test('rejects backup containing foreign SQLite trigger or view', () async {
      final triggeredBackup = await createValidV6Backup('with_trigger.db');
      sqlite3.open(triggeredBackup)
        ..execute(
          'CREATE TRIGGER evil_trigger AFTER INSERT ON users '
          'BEGIN SELECT 1; END;',
        )
        ..close();

      final restorer = SqliteBackupRestorer(dbPath: dbPath);
      final triggerOutcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(triggeredBackup),
      );
      expect(
        triggerOutcome.getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );

      final viewBackup = await createValidV6Backup('with_view.db');
      sqlite3.open(viewBackup)
        ..execute('CREATE VIEW extra_view AS SELECT id FROM users;')
        ..close();
      final viewOutcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(viewBackup),
      );
      expect(
        viewOutcome.getLeft().toNullable(),
        const BackupFailure.invalidBackupFile(),
      );
    });

    test('preserves corrupted app.db AND sidecars byte-for-byte without '
        'readWrite mutation and restores sidecars on rollback', () async {
      final backupPath = await createValidV6Backup('valid_for_sidecar.db');
      final corruptedBytes = <int>[1, 2, 3, 4, 5];
      final journalBytes = <int>[9, 8, 7, 6];
      final walBytes = <int>[11, 22, 33];
      final shmBytes = <int>[44, 55, 66];
      File(dbPath).writeAsBytesSync(corruptedBytes);
      File('$dbPath-journal').writeAsBytesSync(journalBytes);
      File('$dbPath-wal').writeAsBytesSync(walBytes);
      File('$dbPath-shm').writeAsBytesSync(shmBytes);

      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 13),
        swapAndReload:
            ({
              required dbPath,
              required restoredFileName,
              required swapOnDisk,
              required rollbackOnDisk,
            }) async {
              swapOnDisk();
              // Verify sidecars were cleared before swap.
              expect(File('$dbPath-journal').existsSync(), isFalse);
              expect(File('$dbPath-wal').existsSync(), isFalse);
              expect(File('$dbPath-shm').existsSync(), isFalse);
              rollbackOnDisk();
              return false;
            },
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.restoreFailed(),
      );

      const safetyPrefix = 'app.db.pre-restore-20261213T130000Z';
      final safetyDb = File(path.join(tempDir.path, safetyPrefix));
      final safetyJournal = File(
        path.join(tempDir.path, '$safetyPrefix-journal'),
      );
      final safetyWal = File(path.join(tempDir.path, '$safetyPrefix-wal'));
      final safetyShm = File(path.join(tempDir.path, '$safetyPrefix-shm'));

      expect(safetyDb.readAsBytesSync(), corruptedBytes);
      expect(safetyJournal.readAsBytesSync(), journalBytes);
      expect(safetyWal.readAsBytesSync(), walBytes);
      expect(safetyShm.readAsBytesSync(), shmBytes);

      if (Platform.isLinux) {
        expect(FileStat.statSync(safetyJournal.path).mode & 0x1ff, 0x180);
        expect(FileStat.statSync(safetyWal.path).mode & 0x1ff, 0x180);
        expect(FileStat.statSync(safetyShm.path).mode & 0x1ff, 0x180);
      }

      // Rollback must restore exact app.db and all sidecar bytes as well.
      expect(File(dbPath).readAsBytesSync(), corruptedBytes);
      expect(File('$dbPath-journal').readAsBytesSync(), journalBytes);
      expect(File('$dbPath-wal').readAsBytesSync(), walBytes);
      expect(File('$dbPath-shm').readAsBytesSync(), shmBytes);
    });

    test('valid app.db with non-empty hot journal uses read-only byte copy '
        'without mutating hot journal before swap', () async {
      final backupPath = await createValidV6Backup('valid_hot_journal.db');
      final originalDbBytes = File(dbPath).readAsBytesSync();
      final hotJournalBytes = <int>[0xd9, 0xd5, 0x05, 0xf9, 0x20, 0xa1, 0x63];
      File('$dbPath-journal').writeAsBytesSync(hotJournalBytes);

      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        clock: () => DateTime.utc(2026, 12, 13, 14),
      );
      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      final result = outcome.getOrElse((l) => fail('Unexpected failure: $l'));
      final safetyPath = result.safetyBackupPath!;

      expect(File(safetyPath).readAsBytesSync(), originalDbBytes);
      expect(File('$safetyPath-journal').readAsBytesSync(), hotJournalBytes);
      expect(File('$dbPath-journal').existsSync(), isFalse);
    });

    test('rollback when app.db did not exist before restore deletes swapped '
        'file instead of leaving unverified DB', () async {
      File(dbPath).deleteSync();
      final backupPath = await createValidV6Backup('no_prior_db.db');

      final restorer = SqliteBackupRestorer(
        dbPath: dbPath,
        swapAndReload:
            ({
              required dbPath,
              required restoredFileName,
              required swapOnDisk,
              required rollbackOnDisk,
            }) async {
              swapOnDisk();
              expect(File(dbPath).existsSync(), isTrue);
              rollbackOnDisk();
              return false;
            },
      );

      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.restoreFailed(),
      );
      expect(File(dbPath).existsSync(), isFalse);
    });

    test('rejects restore when another process holds an exclusive OS lock on '
        'app.db', () async {
      final backupPath = await createValidV6Backup('locked_target.db');
      const lockScript =
          'import fcntl, sys; '
          'f = open(sys.argv[1], "a+b"); '
          'fcntl.lockf(f.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB); '
          'print("LOCKED", flush=True); '
          'sys.stdin.readline()';
      final lockProcess = await Process.start('python3', <String>[
        '-c',
        lockScript,
        dbPath,
      ]);
      addTearDown(() async {
        try {
          lockProcess.stdin.writeln('unlock');
          await lockProcess.stdin.flush();
        } on Object {
          // Process may already have exited.
        }
        lockProcess.kill();
        await lockProcess.exitCode;
      });

      final firstLine = await lockProcess.stdout
          .transform(const SystemEncoding().decoder)
          .first;
      expect(firstLine.trim(), 'LOCKED');

      final restorer = SqliteBackupRestorer(dbPath: dbPath);
      final outcome = await restorer.restoreBackup(
        backupFilePath: BackupFilePath(backupPath),
      );
      expect(
        outcome.getLeft().toNullable(),
        const BackupFailure.restoreFailed(),
      );
      expect(tempDir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);

      lockProcess.stdin.writeln('unlock');
      await lockProcess.stdin.flush();
      await lockProcess.exitCode;

      final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(activeDb.close);
      final users = await activeDb
          .customSelect('SELECT email FROM users;')
          .get();
      expect(users.single.read<String>('email'), 'current@example.com');
    }, skip: !Platform.isLinux);
  });
}
