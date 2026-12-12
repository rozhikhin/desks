import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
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

    test(
      'returns DatabaseFatalErrorApp when getSupportDirectory throws Error',
      () async {
        var openActionCalled = false;
        var dependenciesWired = false;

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
        );

        expect(widget, isA<DatabaseFatalErrorApp>());
        expect(openActionCalled, isFalse);
        expect(dependenciesWired, isFalse);
      },
    );

    test(
      'returns DatabaseFatalErrorApp when bootstrap.prepare returns Left',
      () async {
        File('${tempDir.path}/app.db').writeAsBytesSync(<int>[1, 2, 3]);
        var databaseOpened = false;
        var dependenciesWired = false;

        final widget = await app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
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

    test('returns DatabaseFatalErrorApp and closes DB when onUpgrade throws '
        'StateError', () async {
      final dbPath = '${tempDir.path}/app.db';
      sqlite3.open(dbPath)
        ..execute('PRAGMA user_version = 1;')
        ..close();

      late _TrackingV2Database trackingDb;
      var dependenciesWired = false;

      final widget = await app_main.buildRootApp(
        getSupportDirectory: () async => tempDir,
        bootstrap: DatabaseBootstrap(),
        openDatabase: (path) =>
            trackingDb = _TrackingV2Database(NativeDatabase(File(path))),
        registerDependencies: (_) => dependenciesWired = true,
      );

      expect(widget, isA<DatabaseFatalErrorApp>());
      expect(trackingDb.closeCalled, isTrue);
      expect(dependenciesWired, isFalse);
    });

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
