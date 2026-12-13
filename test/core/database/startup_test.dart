import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/main.dart' as app_main;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('buildRootApp startup boundary', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('startup_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('H1: DatabaseBootstrap and AppDatabase share latestSchemaVersion', () {
      final memoryDb = AppDatabase(NativeDatabase.memory());
      addTearDown(memoryDb.close);

      expect(
        DatabaseBootstrap().targetSchemaVersion,
        AppDatabase.latestSchemaVersion,
      );
      expect(memoryDb.schemaVersion, AppDatabase.latestSchemaVersion);
    });

    test(
      'returns DatabaseFatalErrorApp with errorType when getSupportDirectory '
      'throws Error',
      () async {
        var openActionCalled = false;
        var dependenciesWired = false;
        final logFile = File('${tempDir.path}/desks.log');

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () =>
              Future<Directory>.error(StateError('no dir')),
          bootstrap: DatabaseBootstrap(
            openAction: (dbPath) {
              openActionCalled = true;
              return sqlite3.open(dbPath);
            },
          ),
          registerDependencies: (_) => dependenciesWired = true,
          logger: AppLogger(logFile: logFile),
        );

        expect(widget, isA<DatabaseFatalErrorApp>());
        final fatal = widget as DatabaseFatalErrorApp;
        expect(fatal.failure, isNull);
        expect(fatal.errorType, 'StateError');
        expect(fatal.databaseUnmodified, isTrue);
        expect(fatal.logPath, logFile.path);
        expect(
          logFile.readAsStringSync(),
          contains('Application startup failed'),
        );
        expect(openActionCalled, isFalse);
        expect(dependenciesWired, isFalse);
      },
    );

    test('returns DatabaseFatalErrorApp with failure and dbPath when '
        'bootstrap.prepare returns Left', () async {
      final dbPath = '${tempDir.path}/app.db';
      File(dbPath).writeAsBytesSync(<int>[1, 2, 3]);
      var databaseOpened = false;
      var dependenciesWired = false;
      final logFile = File('${tempDir.path}/desks.log');

      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(),
        openDatabase: (_) {
          databaseOpened = true;
          return AppDatabase(NativeDatabase.memory());
        },
        registerDependencies: (_) => dependenciesWired = true,
        logger: AppLogger(logFile: logFile),
      );

      expect(widget, isA<DatabaseFatalErrorApp>());
      final fatal = widget as DatabaseFatalErrorApp;
      expect(fatal.failure, isA<DatabaseCorrupted>());
      expect(fatal.dbPath, dbPath);
      expect(fatal.logPath, logFile.path);
      expect(fatal.databaseUnmodified, isTrue);
      expect(logFile.readAsStringSync(), contains('Database bootstrap failed'));
      expect(databaseOpened, isFalse);
      expect(dependenciesWired, isFalse);
    });

    test(
      'returns DatabaseFatalErrorApp when bootstrap.prepare throws StateError',
      () async {
        File('${tempDir.path}/app.db').writeAsBytesSync(<int>[1, 2, 3]);
        var databaseOpened = false;
        var dependenciesWired = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(
            openAction: (_) => throw StateError('unexpected error'),
          ),
          openDatabase: (_) {
            databaseOpened = true;
            return AppDatabase(NativeDatabase.memory());
          },
          registerDependencies: (_) => dependenciesWired = true,
        );

        expect(widget, isA<DatabaseFatalErrorApp>());
        expect(databaseOpened, isFalse);
        expect(dependenciesWired, isFalse);
      },
    );

    test('returns DatabaseFatalErrorApp, keeps backup + marker, and closes '
        'DB when onUpgrade throws StateError', () async {
      final dbPath = '${tempDir.path}/app.db';
      const fromVersion = AppDatabase.latestSchemaVersion;
      const futureVersion = fromVersion + 1;
      sqlite3.open(dbPath)
        ..execute('PRAGMA user_version = $fromVersion;')
        ..close();

      late _TrackingFutureDatabase trackingDb;
      var dependenciesWired = false;

      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(targetSchemaVersion: futureVersion),
        openDatabase: (path) =>
            trackingDb = _TrackingFutureDatabase(NativeDatabase(File(path))),
        registerDependencies: (_) => dependenciesWired = true,
      );

      expect(widget, isA<DatabaseFatalErrorApp>());
      expect(trackingDb.closeCalled, isTrue);
      expect(dependenciesWired, isFalse);
      expect(
        File(DatabaseBootstrap.preMigrationBackupPath(dbPath, fromVersion))
            .existsSync(),
        isTrue,
      );
      expect(
        File(DatabaseBootstrap.migrationMarkerPath(dbPath, fromVersion))
            .existsSync(),
        isTrue,
      );
    });

    test('archives backup and deletes marker after Drift onUpgrade v1 -> v4 '
        'succeeds', () async {
      final dbPath = '${tempDir.path}/app.db';
      sqlite3.open(dbPath)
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
          "VALUES ('u1', 'user@example.com', 'hash', 1);",
        )
        ..close();

      late _TrackingLatestDatabase openedDb;
      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 12, 17),
        ),
        openDatabase: (path) =>
            openedDb = _TrackingLatestDatabase(NativeDatabase(File(path))),
        registerDependencies: (_) {},
        onDependenciesReady: () {},
        buildApp: () => const DesksApp(),
      );
      addTearDown(openedDb.close);

      expect(widget, isA<DesksApp>());
      expect(
        File(DatabaseBootstrap.preMigrationBackupPath(dbPath, 1)).existsSync(),
        isFalse,
      );
      expect(
        File(DatabaseBootstrap.migrationMarkerPath(dbPath, 1)).existsSync(),
        isFalse,
      );
      expect(
        File('$dbPath.pre-migration-v1-20261212T170000Z').existsSync(),
        isTrue,
      );
      expect(await openedDb.settingsDao.loadBackupSettings(), isNull);
      final users = await openedDb.customSelect('SELECT * FROM users').get();
      expect(users, hasLength(1));
    });

    test('archives backup and deletes marker after Drift onUpgrade v2 -> v3 '
        'succeeds', () async {
      final dbPath = '${tempDir.path}/app.db';
      sqlite3.open(dbPath)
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
          "VALUES ('u1', 'user@example.com', 'hash', 1);",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b1', 'u1', 'Работа', '#0079BF', 2);",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l1', 'b1', 'Сделать', 1024.0);",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, created_at) '
          "VALUES ('c1', 'l1', 'Задача', '', 1024.0, 3);",
        )
        ..close();

      late _TrackingLatestDatabase openedDb;
      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 13, 12),
        ),
        openDatabase: (path) =>
            openedDb = _TrackingLatestDatabase(NativeDatabase(File(path))),
        registerDependencies: (_) {},
        onDependenciesReady: () {},
        buildApp: () => const DesksApp(),
      );
      addTearDown(openedDb.close);

      expect(widget, isA<DesksApp>());
      expect(
        File(DatabaseBootstrap.preMigrationBackupPath(dbPath, 2)).existsSync(),
        isFalse,
      );
      expect(
        File(DatabaseBootstrap.migrationMarkerPath(dbPath, 2)).existsSync(),
        isFalse,
      );
      expect(
        File('$dbPath.pre-migration-v2-20261213T120000Z').existsSync(),
        isTrue,
      );
      final lists = await openedDb
          .customSelect('SELECT color_hex FROM board_lists')
          .get();
      final cards = await openedDb
          .customSelect('SELECT color_hex FROM cards')
          .get();
      expect(lists.single.readNullable<String>('color_hex'), isNull);
      expect(cards.single.readNullable<String>('color_hex'), isNull);
    });

    test('archives backup and deletes marker after Drift onUpgrade v4 -> v5 '
        'succeeds', () async {
      final dbPath = '${tempDir.path}/app.db';
      sqlite3.open(dbPath)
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
          "VALUES ('u1', 'user@example.com', 'hash', 1);",
        )
        ..close();

      late _TrackingLatestDatabase openedDb;
      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 13, 16, 30),
        ),
        openDatabase: (path) =>
            openedDb = _TrackingLatestDatabase(NativeDatabase(File(path))),
        registerDependencies: (_) {},
        onDependenciesReady: () {},
        buildApp: () => const DesksApp(),
      );
      addTearDown(openedDb.close);

      expect(widget, isA<DesksApp>());
      expect(
        File(DatabaseBootstrap.preMigrationBackupPath(dbPath, 4)).existsSync(),
        isFalse,
      );
      expect(
        File(DatabaseBootstrap.migrationMarkerPath(dbPath, 4)).existsSync(),
        isFalse,
      );
      expect(
        File('$dbPath.pre-migration-v4-20261213T163000Z').existsSync(),
        isTrue,
      );
      expect(await openedDb.settingsDao.loadUserSettings('u1'), isNull);
    });

    test(
      'wires dependencies and returns DesksApp when startup succeeds',
      () async {
        late _TrackingLatestDatabase openedDb;
        var wired = false;
        var readyCalled = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
          openDatabase: (path) =>
              openedDb = _TrackingLatestDatabase(NativeDatabase(File(path))),
          registerDependencies: (db) {
            expect(db, same(openedDb));
            wired = true;
          },
          onDependenciesReady: () => readyCalled = true,
        );
        addTearDown(openedDb.close);

        expect(widget, isA<DesksApp>());
        expect(wired, isTrue);
        expect(readyCalled, isTrue);
        expect(openedDb.closeCalled, isFalse);
      },
    );

    test(
      'resets dependencies, marks databaseUnmodified=false, and closes DB when '
      'onDependenciesReady throws',
      () async {
        late _TrackingLatestDatabase openedDb;
        var resetCalled = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
          openDatabase: (path) =>
              openedDb = _TrackingLatestDatabase(NativeDatabase(File(path))),
          registerDependencies: (_) {},
          resetDependencies: () async {
            resetCalled = true;
          },
          onDependenciesReady: () => throw StateError('init failed'),
        );

        expect(widget, isA<DatabaseFatalErrorApp>());
        final fatal = widget as DatabaseFatalErrorApp;
        expect(fatal.databaseUnmodified, isFalse);
        expect(fatal.errorType, 'StateError');
        expect(resetCalled, isTrue);
        expect(openedDb.closeCalled, isTrue);
      },
    );

    test('triggers startup backup via default onDependenciesReady when '
        'isEnabled && backupOnStartup', () async {
      final dbPath = '${tempDir.path}/app.db';
      final backupDir = Directory('${tempDir.path}/startup_backups');
      final seedDb = AppDatabase(NativeDatabase(File(dbPath)));
      await seedDb.settingsDao.saveBackupSettings(
        isEnabled: true,
        directoryPath: backupDir.path,
        backupOnStartup: true,
        retentionDays: 30,
      );
      await seedDb.close();

      addTearDown(sl.reset);

      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        registerDependencies: (db) => configureDependencies(
          database: db,
          dbPath: dbPath,
          sessionStorage: _StubSessionStorage(),
        ),
      );

      expect(widget, isA<DesksApp>());

      // Wait for background startup backup Isolate.run to complete.
      final deadline = DateTime.now().add(const Duration(seconds: 15));
      while (sl<BackupService>().currentStatus is BackupRunIdle ||
          sl<BackupService>().currentStatus is BackupRunRunning) {
        if (DateTime.now().isAfter(deadline)) {
          fail(
            'Startup backup did not finish: '
            '${sl<BackupService>().currentStatus}',
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      expect(sl<BackupService>().currentStatus, isA<BackupRunSucceeded>());
      expect(backupDir.existsSync(), isTrue);
      final createdFiles = backupDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.db'))
          .toList();
      expect(createdFiles, hasLength(1));
    });
  });
}

final class _StubSessionStorage implements ISessionStorage {
  @override
  Future<void> deleteCurrentUserId() async {}

  @override
  Future<String?> readCurrentUserId() async => null;

  @override
  Future<void> writeCurrentUserId(String userId) async {}
}

final class _TrackingLatestDatabase extends AppDatabase {
  new(super.e);

  bool closeCalled = false;

  @override
  Future<void> close() {
    closeCalled = true;
    return super.close();
  }
}

final class _TrackingFutureDatabase extends _TrackingLatestDatabase {
  new(super.e);

  @override
  int get schemaVersion => AppDatabase.latestSchemaVersion + 1;
}
