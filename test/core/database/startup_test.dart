import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/main.dart' as app_main;
import 'package:drift/drift.dart' hide isNotNull, isNull;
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
      sqlite3.open(dbPath)
        ..execute('PRAGMA user_version = 1;')
        ..close();

      late _TrackingV2Database trackingDb;
      var dependenciesWired = false;

      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(targetSchemaVersion: 2),
        openDatabase: (path) =>
            trackingDb = _TrackingV2Database(NativeDatabase(File(path))),
        registerDependencies: (_) => dependenciesWired = true,
      );

      expect(widget, isA<DatabaseFatalErrorApp>());
      expect(trackingDb.closeCalled, isTrue);
      expect(dependenciesWired, isFalse);
      expect(
        File(DatabaseBootstrap.preMigrationBackupPath(dbPath, 1)).existsSync(),
        isTrue,
      );
      expect(
        File(DatabaseBootstrap.migrationMarkerPath(dbPath, 1)).existsSync(),
        isTrue,
      );
    });

    test(
      'archives backup and deletes marker after Drift onUpgrade succeeds',
      () async {
        final dbPath = '${tempDir.path}/app.db';
        sqlite3.open(dbPath)
          ..execute('PRAGMA user_version = 1;')
          ..close();

        late _SuccessfulV2Database openedDb;
        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(
            targetSchemaVersion: 2,
            clock: () => DateTime.utc(2026, 12, 12, 17),
          ),
          openDatabase: (path) =>
              openedDb = _SuccessfulV2Database(NativeDatabase(File(path))),
          registerDependencies: (_) {},
          onDependenciesReady: () {},
          buildApp: () => const DesksApp(),
        );
        addTearDown(openedDb.close);

        expect(widget, isA<DesksApp>());
        expect(
          File(DatabaseBootstrap.preMigrationBackupPath(dbPath, 1))
              .existsSync(),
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
      },
    );

    test(
      'wires dependencies and returns DesksApp when startup succeeds',
      () async {
        late _TrackingV1Database openedDb;
        var wired = false;
        var readyCalled = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
          openDatabase: (path) =>
              openedDb = _TrackingV1Database(NativeDatabase(File(path))),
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
        late _TrackingV1Database openedDb;
        var resetCalled = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
          openDatabase: (path) =>
              openedDb = _TrackingV1Database(NativeDatabase(File(path))),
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
  });
}

final class _TrackingV1Database extends AppDatabase {
  new(super.e);

  bool closeCalled = false;

  @override
  Future<void> close() {
    closeCalled = true;
    return super.close();
  }
}

final class _TrackingV2Database extends _TrackingV1Database {
  new(super.e);

  @override
  int get schemaVersion => 2;
}

final class _SuccessfulV2Database extends _TrackingV1Database {
  new(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onUpgrade: (migrator, from, to) async {},
      beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON;'),
    );
  }
}
