import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/domain/failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('openspec/project.md — Надёжность данных', () {
    late Directory tempDir;
    late String dbPath;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('database_bootstrap_');
      dbPath = '${tempDir.path}/app.db';
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('Scenario: первый запуск без файла базы — '
        'Right(previousVersion: 0), файл не создаётся', () async {
      var migrations = 0;
      final result = await DatabaseBootstrap(
        migrationRunner:
            ({
              required dbPath,
              required fromVersion,
              required toVersion,
            }) async {
              migrations += 1;
            },
      ).prepare(dbPath);

      final success = _success(result);
      expect(success.previousVersion, 0);
      expect(success.backupPath, isNull);
      expect(File(dbPath).existsSync(), isFalse);
      expect(migrations, 0);
      expect(_namesIn(tempDir), isEmpty);
    });

    test('Scenario: первый запуск создаёт родительский каталог '
        'и не создаёт файл базы', () async {
      final nestedDir = Directory('${tempDir.path}/nested');
      final nestedDb = '${nestedDir.path}/app.db';
      expect(nestedDir.existsSync(), isFalse);

      final success = _success(await DatabaseBootstrap().prepare(nestedDb));

      expect(success.previousVersion, 0);
      expect(success.backupPath, isNull);
      expect(nestedDir.existsSync(), isTrue);
      expect(File(nestedDb).existsSync(), isFalse);
    });

    test('Scenario: родительский путь занят файлом — '
        'openFailed, файл-блокировщик не меняется', () async {
      final blocker = File('${tempDir.path}/blocker')
        ..writeAsBytesSync(const [7, 7, 7]);
      final nestedDb = '${blocker.path}/app.db';
      final before = blocker.readAsBytesSync();

      _expectFailure(await DatabaseBootstrap().prepare(nestedDb), (failure) {
        expect(failure, isA<DatabaseOpenFailed>());
        expect((failure as DatabaseOpenFailed).dbPath, nestedDb);
      });

      expect(blocker.readAsBytesSync(), before);
      expect(File(nestedDb).existsSync(), isFalse);
    });

    test('Scenario: валидная база с user_version == targetSchemaVersion — '
        'Right, резервная копия не создаётся', () async {
      const currentVersion = AppDatabase.latestSchemaVersion;
      _createDatabase(
        path: dbPath,
        userVersion: currentVersion,
        names: const ['alpha'],
      );
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
      );

      expect(success.previousVersion, currentVersion);
      expect(success.backupPath, isNull);
      expect(hooks.backups, 0);
      expect(hooks.migrations, 0);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(_namesIn(tempDir), ['app.db']);
      _expectDatabase(
        path: dbPath,
        userVersion: currentVersion,
        names: const ['alpha'],
      );
    });

    test(
      'Scenario: существующая база с user_version <= 0 — '
      'corruptedDatabase, без резервной копии и без изменения app.db',
      () async {
        for (final version in <int>[0, -1]) {
          final caseDir = Directory('${tempDir.path}/ver_$version')
            ..createSync();
          final caseDb = '${caseDir.path}/app.db';
          _createDatabase(
            path: caseDb,
            userVersion: version,
            names: const ['a'],
          );
          final before = File(caseDb).readAsBytesSync();
          final hooks = _HookCounters();

          _expectFailure(
            await DatabaseBootstrap(
              backupAction: hooks.failBackup,
              migrationRunner: hooks.migration,
            ).prepare(caseDb),
            (failure) {
              expect(failure, isA<DatabaseCorrupted>());
              expect((failure as DatabaseCorrupted).dbPath, caseDb);
            },
          );

          expect(hooks.backups, 0);
          expect(hooks.migrations, 0);
          expect(File(caseDb).readAsBytesSync(), before);
          expect(_namesIn(caseDir), ['app.db']);
        }
      },
    );

    test('Scenario: повреждённый файл (мусорные байты) — '
        'corruptedDatabase, байты app.db не меняются', () async {
      final original = List<int>.generate(32, (index) => index + 1);
      File(dbPath).writeAsBytesSync(original);

      _expectFailure(await DatabaseBootstrap().prepare(dbPath), (failure) {
        expect(failure, isA<DatabaseCorrupted>());
        expect((failure as DatabaseCorrupted).dbPath, dbPath);
      });

      expect(File(dbPath).readAsBytesSync(), original);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test('Scenario: пустой файл 0 байт — '
        'corruptedDatabase, байты app.db не меняются', () async {
      File(dbPath).writeAsBytesSync(const <int>[]);

      _expectFailure(await DatabaseBootstrap().prepare(dbPath), (failure) {
        expect(failure, isA<DatabaseCorrupted>());
        expect((failure as DatabaseCorrupted).dbPath, dbPath);
      });

      expect(File(dbPath).readAsBytesSync(), isEmpty);
      expect(File(dbPath).lengthSync(), 0);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test(
      'Scenario: апгрейд user_version 1 → targetSchemaVersion 2 — '
      'архивирует pre-migration-v1 с timestamp, удаляет маркер и .tmp',
      () async {
        const original = ['alpha', 'beta'];
        _createDatabase(path: dbPath, userVersion: 1, names: original);
        final backupPath = DatabaseBootstrap.preMigrationBackupPath(dbPath, 1);
        final archivedPath = '$backupPath-20261212T150000Z';
        final markerPath = DatabaseBootstrap.migrationMarkerPath(dbPath, 1);
        final seen = _HookCounters();

        final success = _success(
          await DatabaseBootstrap(
            targetSchemaVersion: 2,
            clock: () => DateTime.utc(2026, 12, 12, 15),
            migrationRunner:
                ({
                  required dbPath,
                  required fromVersion,
                  required toVersion,
                }) async {
                  expect(File(backupPath).existsSync(), isTrue);
                  expect(File(markerPath).existsSync(), isTrue);
                  seen
                    ..migrations += 1
                    ..migrationFrom = fromVersion
                    ..migrationTo = toVersion
                    ..migrationPath = dbPath;
                  final database = sqlite3.open(dbPath);
                  try {
                    database
                      ..userVersion = toVersion
                      ..execute("INSERT INTO items (name) VALUES ('migrated')");
                  } finally {
                    database.close();
                  }
                },
          ).prepare(dbPath),
        );

        expect(success.previousVersion, 1);
        expect(success.backupPath, archivedPath);
        expect(seen.migrations, 1);
        expect(seen.migrationFrom, 1);
        expect(seen.migrationTo, 2);
        expect(seen.migrationPath, dbPath);
        expect(File(backupPath).existsSync(), isFalse);
        expect(File(markerPath).existsSync(), isFalse);
        expect(File('$backupPath.tmp').existsSync(), isFalse);
        expect(_namesIn(tempDir), [
          'app.db',
          'app.db.pre-migration-v1-20261212T150000Z',
        ]);
        _expectDatabase(path: archivedPath, userVersion: 1, names: original);
        _expectDatabase(
          path: dbPath,
          userVersion: 2,
          names: const ['alpha', 'beta', 'migrated'],
        );
      },
    );

    test('Scenario: повторный апгрейд при активном маркере сохраняет валидный '
        'pre-migration-v1 и удаляет старый .tmp', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final backupPath = DatabaseBootstrap.preMigrationBackupPath(dbPath, 1);
      final markerPath = DatabaseBootstrap.migrationMarkerPath(dbPath, 1);
      final tmpPath = '$backupPath.tmp';
      _createDatabase(path: backupPath, userVersion: 1, names: const ['kept']);
      final keptBytes = File(backupPath).readAsBytesSync();
      File(markerPath).writeAsStringSync('from=1\nto=2\n');
      File(tmpPath).writeAsBytesSync(const [1, 2, 3]);
      final hooks = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 12, 15, 30),
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
      );

      final archivedPath = '$backupPath-20261212T153000Z';
      expect(success.previousVersion, 1);
      expect(success.backupPath, archivedPath);
      expect(hooks.backups, 0);
      expect(hooks.migrations, 1);
      expect(File(archivedPath).readAsBytesSync(), keptBytes);
      expect(File(markerPath).existsSync(), isFalse);
      expect(File(tmpPath).existsSync(), isFalse);
      expect(_namesIn(tempDir), [
        'app.db',
        'app.db.pre-migration-v1-20261212T153000Z',
      ]);
    });

    test('M1: без маркера или при невалидной копии создаётся свежий бэкап, '
        'а повторное обновление после отката сохраняет новые данные', () async {
      // 1. Stale invalid file without marker is replaced with fresh backup.
      _createDatabase(path: dbPath, userVersion: 1, names: const ['v1_fresh']);
      final backupPath = DatabaseBootstrap.preMigrationBackupPath(dbPath, 1);
      File(backupPath).writeAsBytesSync(const [9, 8, 7, 6, 5, 4, 3]);

      final first = _success(
        await DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 12, 15),
          migrationRunner:
              ({
                required dbPath,
                required fromVersion,
                required toVersion,
              }) async {
                final db = sqlite3.open(dbPath);
                try {
                  db.userVersion = toVersion;
                } finally {
                  db.close();
                }
              },
        ).prepare(dbPath),
      );
      final firstArchive = '$backupPath-20261212T150000Z';
      expect(first.backupPath, firstArchive);
      _expectDatabase(path: firstArchive, userVersion: 1, names: ['v1_fresh']);

      // 2. Simulate rollback to v1 + months of new work, then second upgrade.
      File(firstArchive).copySync(dbPath);
      final rolledBack = sqlite3.open(dbPath);
      try {
        rolledBack.execute("INSERT INTO items (name) VALUES ('new_work')");
      } finally {
        rolledBack.close();
      }

      final second = _success(
        await DatabaseBootstrap(
          clock: () => DateTime.utc(2026, 12, 12, 16),
          migrationRunner:
              ({
                required dbPath,
                required fromVersion,
                required toVersion,
              }) async {
                final db = sqlite3.open(dbPath);
                try {
                  db.userVersion = toVersion;
                } finally {
                  db.close();
                }
              },
        ).prepare(dbPath),
      );
      final secondArchive = '$backupPath-20261212T160000Z';
      expect(second.backupPath, secondArchive);
      _expectDatabase(
        path: secondArchive,
        userVersion: 1,
        names: const ['v1_fresh', 'new_work'],
      );
    });

    test('Scenario: сбой backupAction — backupFailed, .tmp удалён, '
        'миграция не запускается, байты app.db не меняются', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      _expectFailure(
        await DatabaseBootstrap(
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
        (failure) {
          expect(failure, isA<DatabaseBackupFailed>());
          final backupFailure = failure as DatabaseBackupFailed;
          expect(backupFailure.dbPath, dbPath);
          expect(backupFailure.backupPath, '$dbPath.pre-migration-v1');
        },
      );

      expect(hooks.backups, 1);
      expect(hooks.migrations, 0);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(File('$dbPath.pre-migration-v1').existsSync(), isFalse);
      expect(File('$dbPath.pre-migration-v1.tmp').existsSync(), isFalse);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test(
      'Scenario: сбой migrationRunner (Exception и Error) — migrationFailed, '
      'pre-migration-v1 и маркер остаются на месте',
      () async {
        const original = ['alpha', 'beta'];
        _createDatabase(path: dbPath, userVersion: 1, names: original);
        final before = File(dbPath).readAsBytesSync();
        final backupPath = DatabaseBootstrap.preMigrationBackupPath(dbPath, 1);
        final expectedPath = dbPath;
        var migrations = 0;

        _expectFailure(
          await DatabaseBootstrap(
            targetSchemaVersion: 2,
            migrationRunner:
                ({
                  required dbPath,
                  required fromVersion,
                  required toVersion,
                }) async {
                  migrations += 1;
                  expect(dbPath, expectedPath);
                  expect(fromVersion, 1);
                  expect(toVersion, 2);
                  throw StateError('migration failed');
                },
          ).prepare(dbPath),
          (failure) {
            expect(failure, isA<DatabaseMigrationFailed>());
            final migration = failure as DatabaseMigrationFailed;
            expect(migration.dbPath, dbPath);
            expect(migration.fromVersion, 1);
            expect(migration.toVersion, 2);
          },
        );

        expect(migrations, 1);
        expect(File(dbPath).readAsBytesSync(), before);
        expect(File('$backupPath.tmp').existsSync(), isFalse);
        _expectDatabase(path: backupPath, userVersion: 1, names: original);
        expect(_namesIn(tempDir), [
          'app.db',
          'app.db.migration-in-progress-v1',
          'app.db.pre-migration-v1',
        ]);
      },
    );

    test('Scenario: user_version больше targetSchemaVersion — '
        'unsupportedSchemaVersion, app.db не меняется', () async {
      const targetVersion = AppDatabase.latestSchemaVersion;
      const futureVersion = targetVersion + 1;
      _createDatabase(
        path: dbPath,
        userVersion: futureVersion,
        names: const ['alpha'],
      );
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      _expectFailure(
        await DatabaseBootstrap(
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
        (failure) {
          expect(failure, isA<DatabaseUnsupportedSchemaVersion>());
          final unsupported = failure as DatabaseUnsupportedSchemaVersion;
          expect(unsupported.dbPath, dbPath);
          expect(unsupported.userVersion, futureVersion);
          expect(unsupported.targetSchemaVersion, targetVersion);
        },
      );

      expect(hooks.backups, 0);
      expect(hooks.migrations, 0);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test(
      'файл базы без права чтения — openFailed, длина файла та же',
      () async {
        _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
        final before = File(dbPath).readAsBytesSync();
        final chmod = Process.runSync('chmod', ['000', dbPath]);
        expect(chmod.exitCode, 0);
        try {
          _expectFailure(await DatabaseBootstrap().prepare(dbPath), (failure) {
            expect(failure, isA<DatabaseOpenFailed>());
            expect((failure as DatabaseOpenFailed).dbPath, dbPath);
          });
          expect(File(dbPath).lengthSync(), before.length);
        } finally {
          Process.runSync('chmod', ['644', dbPath]);
        }
        expect(File(dbPath).readAsBytesSync(), before);
      },
    );

    test('Scenario: PRAGMA quick_check вернул не ok — '
        'corruptedDatabase, байты app.db не меняются', () async {
      final original = _tinyDatabaseBytes();
      final offset = _offsetWhere(original, (rows, error) {
        return error == null &&
            rows != null &&
            rows.length == 1 &&
            rows.first.values.isNotEmpty &&
            rows.first.values.first != 'ok';
      });
      final corrupted = _xor(original, offset);
      File(dbPath).writeAsBytesSync(corrupted);

      _expectFailure(await DatabaseBootstrap().prepare(dbPath), (failure) {
        expect(failure, isA<DatabaseCorrupted>());
        final database = failure as DatabaseCorrupted;
        expect(database.dbPath, dbPath);
        expect(database.message, contains('PRAGMA quick_check returned'));
        expect(database.message, isNot(contains('returned ok')));
      });

      expect(File(dbPath).readAsBytesSync(), corrupted);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test('битое сообщение quick_check не срывает prepare: '
        'corruptedDatabase, байты app.db не меняются', () async {
      final original = _tinyDatabaseBytes();
      final offset = _offsetWhere(original, (rows, error) {
        return error is FormatException;
      });
      final corrupted = _xor(original, offset);
      File(dbPath).writeAsBytesSync(corrupted);

      _expectFailure(await DatabaseBootstrap().prepare(dbPath), (failure) {
        expect(failure, isA<DatabaseCorrupted>());
        expect((failure as DatabaseCorrupted).dbPath, dbPath);
      });

      expect(File(dbPath).readAsBytesSync(), corrupted);
    });

    test('сбой удаления .tmp после ошибки backup — backupFailed, '
        'байты app.db не меняются', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      try {
        _expectFailure(
          await DatabaseBootstrap(
            backupAction: (source, dest) async {
              final locked = Process.runSync('chmod', ['555', tempDir.path]);
              expect(locked.exitCode, 0);
              throw Exception('backup failed');
            },
          ).prepare(dbPath),
          (failure) {
            expect(failure, isA<DatabaseBackupFailed>());
            final backup = failure as DatabaseBackupFailed;
            expect(backup.dbPath, dbPath);
            expect(backup.backupPath, '$dbPath.pre-migration-v1');
            expect(backup.message, contains('backup failed'));
            expect(backup.message, contains('Permission denied'));
          },
        );
        expect(File(dbPath).lengthSync(), before.length);
      } finally {
        Process.runSync('chmod', ['755', tempDir.path]);
      }
      expect(File(dbPath).readAsBytesSync(), before);
      expect(File('$dbPath.pre-migration-v1').existsSync(), isFalse);
    });

    test('DatabaseBootstrapResult равен по версии и пути копии', () {
      const left = DatabaseBootstrapResult(previousVersion: 1, backupPath: 'a');
      const right = DatabaseBootstrapResult(
        previousVersion: 1,
        backupPath: 'a',
      );
      const other = DatabaseBootstrapResult(
        previousVersion: 0,
        backupPath: null,
      );

      expect(left, right);
      expect(left.hashCode, right.hashCode);
      expect(left, isNot(equals(other)));
      expect(identical(left, left), isTrue);
      expect(
        left.toString(),
        'DatabaseBootstrapResult(previousVersion: 1, backupPath: a)',
      );
    });

    test(
      'recovers hot rollback journal left after crash without failing startup',
      () async {
        _writeHotJournalFixture(dbPath);

        // Prove the fixture reproduces the pre-fix read-only rollback failure.
        final probe = sqlite3.open(dbPath, mode: OpenMode.readOnly);
        try {
          expect(
            () => probe.select('PRAGMA quick_check;'),
            throwsA(
              isA<SqliteException>().having(
                (error) => error.extendedResultCode,
                'extendedResultCode',
                SqlExtendedError.SQLITE_READONLY_ROLLBACK,
              ),
            ),
          );
        } finally {
          probe.close();
        }

        final prepared = await DatabaseBootstrap(targetSchemaVersion: 1)
            .prepare(dbPath);
        final result = _success(prepared);

        expect(result.previousVersion, 1);
        expect(result.backupPath, isNull);
        expect(File('$dbPath-journal').existsSync(), isFalse);
        _expectDatabase(path: dbPath, userVersion: 1, names: ['committed']);
      },
    );

    test(
      'recovers WAL journal left after crash without failing startup',
      () async {
        _writeHotWalFixture(dbPath);
        expect(File('$dbPath-wal').lengthSync(), greaterThan(0));
        expect(File('$dbPath-shm').existsSync(), isFalse);

        final prepared = await DatabaseBootstrap(targetSchemaVersion: 1)
            .prepare(dbPath);
        final result = _success(prepared);

        expect(result.previousVersion, 1);
        expect(result.backupPath, isNull);
        _expectDatabase(
          path: dbPath,
          userVersion: 1,
          names: ['initial', 'in_wal_committed'],
        );
      },
    );

    test('read-only directory with unrecovered WAL reports openFailed, not '
        'corruptedDatabase', () async {
      if (_isRootUser()) {
        markTestSkipped('chmod permission tests require a non-root user');
        return;
      }
      final roDir = Directory('${tempDir.path}/readonly_wal_dir')..createSync();
      final roDbPath = '${roDir.path}/app.db';
      _writeHotWalFixture(roDbPath);
      Process.runSync('chmod', ['555', roDir.path]);
      addTearDown(() => Process.runSync('chmod', ['755', roDir.path]));

      final prepared = await DatabaseBootstrap().prepare(roDbPath);
      _expectFailure(
        prepared,
        (failure) => expect(failure, isA<DatabaseOpenFailed>()),
      );
    });

    test('read-only app.db without hot journal still passes via read-only '
        'fallback', () async {
      if (_isRootUser()) {
        markTestSkipped('chmod permission tests require a non-root user');
        return;
      }
      _createDatabase(path: dbPath, userVersion: 1, names: ['alice']);
      Process.runSync('chmod', ['444', dbPath]);
      addTearDown(() => Process.runSync('chmod', ['644', dbPath]));

      final prepared = await DatabaseBootstrap(targetSchemaVersion: 1)
          .prepare(dbPath);
      final result = _success(prepared);
      expect(result.previousVersion, 1);
      expect(result.backupPath, isNull);
    });

    test('read-only directory with hot journal reports openFailed, not '
        'corruptedDatabase', () async {
      if (_isRootUser()) {
        markTestSkipped('chmod permission tests require a non-root user');
        return;
      }
      final roDir = Directory('${tempDir.path}/readonly_dir')..createSync();
      final roDbPath = '${roDir.path}/app.db';
      _writeHotJournalFixture(roDbPath);
      Process.runSync('chmod', ['555', roDir.path]);
      addTearDown(() => Process.runSync('chmod', ['755', roDir.path]));

      final prepared = await DatabaseBootstrap().prepare(roDbPath);
      _expectFailure(
        prepared,
        (failure) => expect(failure, isA<DatabaseOpenFailed>()),
      );
    });

    test('classifies open-time SqliteException codes into openFailed vs '
        'corruptedDatabase', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: ['alice']);

      for (final code in <int>[
        SqlError.SQLITE_BUSY,
        SqlError.SQLITE_LOCKED,
        SqlError.SQLITE_CANTOPEN,
        SqlExtendedError.SQLITE_READONLY_ROLLBACK,
        SqlError.SQLITE_PERM,
        SqlError.SQLITE_IOERR,
        999,
      ]) {
        final bootstrap = DatabaseBootstrap(
          openAction: (_) => throw SqliteException(
            extendedResultCode: code,
            message: 'err $code',
          ),
        );
        final result = await bootstrap.prepare(dbPath);
        _expectFailure(
          result,
          (failure) => expect(
            failure,
            isA<DatabaseOpenFailed>(),
            reason: 'code $code should map to openFailed',
          ),
        );
      }

      for (final code in <int>[
        SqlError.SQLITE_CORRUPT,
        SqlError.SQLITE_NOTADB,
      ]) {
        final bootstrap = DatabaseBootstrap(
          openAction: (_) => throw SqliteException(
            extendedResultCode: code,
            message: 'corrupt $code',
          ),
        );
        final result = await bootstrap.prepare(dbPath);
        _expectFailure(
          result,
          (failure) => expect(
            failure,
            isA<DatabaseCorrupted>(),
            reason: 'code $code should map to corruptedDatabase',
          ),
        );
      }
    });

    test(
      'classifies quick_check and metadata failures and checks close errors',
      () async {
        _createDatabase(path: dbPath, userVersion: 1, names: ['alice']);

        // quick_check throws SQLITE_BUSY -> openFailed.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) => _StubDatabase(
              onSelect: (sql) {
                if (sql == 'PRAGMA quick_check;') {
                  throw SqliteException(
                    extendedResultCode: SqlError.SQLITE_BUSY,
                    message: 'locked',
                  );
                }
                return _emptyResultSet();
              },
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseOpenFailed>()),
        );

        // quick_check returns empty rows -> corruptedDatabase.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) =>
                _StubDatabase(onSelect: (_) => _emptyResultSet()),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseCorrupted>()),
        );

        // PRAGMA user_version returns non-int -> corruptedDatabase.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) => _StubDatabase(
              onSelect: (sql) => sql == 'PRAGMA quick_check;'
                  ? _singleValueResultSet('ok')
                  : _singleValueResultSet('not-an-int'),
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseCorrupted>()),
        );

        // PRAGMA user_version throws SQLITE_IOERR -> openFailed.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) => _StubDatabase(
              onSelect: (sql) {
                if (sql == 'PRAGMA quick_check;') {
                  return _singleValueResultSet('ok');
                }
                throw SqliteException(
                  extendedResultCode: SqlError.SQLITE_IOERR,
                  message: 'disk io',
                );
              },
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseOpenFailed>()),
        );

        // PRAGMA quick_check throws unclassified code 999 -> openFailed.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) => _StubDatabase(
              onSelect: (_) => throw SqliteException(
                extendedResultCode: 999,
                message: 'operational error',
              ),
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseOpenFailed>()),
        );

        // PRAGMA query_only throws unexpected Exception -> openFailed.
        _expectFailure(
          await DatabaseBootstrap(
            openAction: (_) => _StubDatabase(
              onSelect: (sql) => sql == 'PRAGMA quick_check;'
                  ? _singleValueResultSet('ok')
                  : _singleValueResultSet(1),
              onExecute: (_) => throw Exception('unexpected'),
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseOpenFailed>()),
        );

        // sourceDb.close() throwing after successful inspection -> openFailed.
        _expectFailure(
          await DatabaseBootstrap(
            targetSchemaVersion: 1,
            openAction: (_) => _StubDatabase(
              onSelect: (sql) => sql == 'PRAGMA quick_check;'
                  ? _singleValueResultSet('ok')
                  : _singleValueResultSet(1),
              onClose: () => throw SqliteException(
                extendedResultCode: SqlError.SQLITE_BUSY,
                message: 'busy',
              ),
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseOpenFailed>()),
        );

        // sourceDb.close() throwing after corruption keeps primary failure.
        _expectFailure(
          await DatabaseBootstrap(
            targetSchemaVersion: 1,
            openAction: (_) => _StubDatabase(
              onSelect: (_) => _singleValueResultSet('malformed'),
              onClose: () => throw SqliteException(
                extendedResultCode: SqlError.SQLITE_BUSY,
                message: 'busy',
              ),
            ),
          ).prepare(dbPath),
          (failure) => expect(failure, isA<DatabaseCorrupted>()),
        );

        // sourceDb.close() throwing Error is not retried in finally.
        var closeCalls = 0;
        await expectLater(
          DatabaseBootstrap(
            targetSchemaVersion: 1,
            openAction: (_) => _StubDatabase(
              onSelect: (sql) => sql == 'PRAGMA quick_check;'
                  ? _singleValueResultSet('ok')
                  : _singleValueResultSet(1),
              onClose: () {
                closeCalls++;
                throw StateError('native close error');
              },
            ),
          ).prepare(dbPath),
          throwsStateError,
        );
        expect(closeCalls, 1);
      },
    );

    test('backup handles existing backup dir and closes destination errors '
        'safely', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: ['alice']);
      // Creating a directory at backupPath makes File.lengthSync throw.
      Directory('$dbPath.pre-migration-v1').createSync();

      final dirCollision = await DatabaseBootstrap().prepare(dbPath);
      _expectFailure(
        dirCollision,
        (failure) => expect(failure, isA<DatabaseBackupFailed>()),
      );
      Directory('$dbPath.pre-migration-v1').deleteSync();

      // backupAction fails and destination.close() runs in cleanup.
      final counters = _HookCounters();
      final backupAndCloseFail = await DatabaseBootstrap(
        backupAction: counters.failBackup,
      ).prepare(dbPath);
      _expectFailure(
        backupAndCloseFail,
        (failure) => expect(failure, isA<DatabaseBackupFailed>()),
      );
      expect(counters.backups, 1);
    });

    test('backup fails cleanly when stale .tmp-journal cannot be deleted in '
        'read-only dir', () async {
      if (_isRootUser()) {
        markTestSkipped('chmod permission tests require a non-root user');
        return;
      }
      final lockedDir = Directory('${tempDir.path}/locked_cleanup')
        ..createSync();
      final lockedDbPath = '${lockedDir.path}/app.db';
      _createDatabase(path: lockedDbPath, userVersion: 1, names: ['alice']);
      _createDatabase(
        path: DatabaseBootstrap.preMigrationBackupPath(lockedDbPath, 1),
        userVersion: 1,
        names: ['alice'],
      );
      File(DatabaseBootstrap.migrationMarkerPath(lockedDbPath, 1))
          .writeAsStringSync('from=1\nto=2\n');
      File('$lockedDbPath.pre-migration-v1.tmp-journal')
          .writeAsStringSync('stale');
      Process.runSync('chmod', ['555', lockedDir.path]);
      addTearDown(() => Process.runSync('chmod', ['755', lockedDir.path]));

      final cleanupFail = await DatabaseBootstrap().prepare(lockedDbPath);
      _expectFailure(
        cleanupFail,
        (failure) => expect(failure, isA<DatabaseBackupFailed>()),
      );
    });
  });
}

bool _isRootUser() {
  return Process.runSync('id', ['-u']).stdout.toString().trim() == '0';
}

void _writeHotWalFixture(String targetDbPath) {
  final stagingDir = Directory.systemTemp.createTempSync('hot_wal_stage_');
  try {
    final stagedDbPath = '${stagingDir.path}/app.db';
    final stagedWalPath = '$stagedDbPath-wal';
    final writer = sqlite3.open(stagedDbPath);
    try {
      writer
        ..execute('PRAGMA journal_mode = WAL;')
        ..execute('PRAGMA wal_autocheckpoint = 0;')
        ..execute('PRAGMA synchronous = FULL;')
        ..execute('PRAGMA user_version = 1;')
        ..execute(
          'CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL);',
        )
        ..execute("INSERT INTO items (name) VALUES ('initial');")
        ..execute('PRAGMA wal_checkpoint(FULL);')
        ..execute("INSERT INTO items (name) VALUES ('in_wal_committed');")
        ..execute('PRAGMA cache_size = 1;')
        ..execute('BEGIN IMMEDIATE;');
      for (var i = 0; i < 40; i++) {
        writer.execute(
          "INSERT INTO items (name) VALUES ('uncommitted_${'x' * 200}_$i');",
        );
      }
      // Copy main DB and -wal without -shm to simulate an abrupt process exit.
      File(targetDbPath).writeAsBytesSync(File(stagedDbPath).readAsBytesSync());
      File('$targetDbPath-wal')
          .writeAsBytesSync(File(stagedWalPath).readAsBytesSync());
    } finally {
      writer
        ..execute('ROLLBACK;')
        ..close();
    }
  } finally {
    stagingDir.deleteSync(recursive: true);
  }
}

void _writeHotJournalFixture(String targetDbPath) {
  final stagingDir = Directory.systemTemp.createTempSync('hot_journal_stage_');
  try {
    final stagedDbPath = '${stagingDir.path}/app.db';
    final stagedJournalPath = '$stagedDbPath-journal';
    final writer = sqlite3.open(stagedDbPath);
    try {
      writer
        ..execute('PRAGMA journal_mode = DELETE;')
        ..execute('PRAGMA synchronous = FULL;')
        ..execute('PRAGMA user_version = 1;')
        ..execute(
          'CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL);',
        )
        ..execute("INSERT INTO items (name) VALUES ('committed');")
        ..execute('PRAGMA cache_size = 1;')
        ..execute('BEGIN IMMEDIATE;');
      for (var i = 0; i < 40; i++) {
        writer.execute(
          "INSERT INTO items (name) VALUES ('uncommitted_${'x' * 200}_$i');",
        );
      }
      File(targetDbPath).writeAsBytesSync(File(stagedDbPath).readAsBytesSync());
      File('$targetDbPath-journal')
          .writeAsBytesSync(File(stagedJournalPath).readAsBytesSync());
    } finally {
      writer
        ..execute('ROLLBACK;')
        ..close();
    }
  } finally {
    stagingDir.deleteSync(recursive: true);
  }
}

ResultSet _emptyResultSet() => ResultSet(const <String>[], null, const []);

ResultSet _singleValueResultSet(Object? value) {
  return ResultSet(
    const <String>['value'],
    null,
    <List<Object?>>[
      <Object?>[value],
    ],
  );
}

final class _StubDatabase extends Fake implements Database {
  new({required this.onSelect, this.onExecute, this.onClose});

  final ResultSet Function(String sql) onSelect;
  final void Function(String sql)? onExecute;
  final void Function()? onClose;

  @override
  ResultSet select(String sql, [List<Object?> parameters = const []]) {
    return onSelect(sql);
  }

  @override
  void execute(String sql, [List<Object?> parameters = const []]) {
    onExecute?.call(sql);
  }

  @override
  void close() {
    onClose?.call();
  }
}

List<int> _tinyDatabaseBytes() {
  final dir = Directory.systemTemp.createTempSync('database_bootstrap_tiny_');
  final path = '${dir.path}/tiny.db';
  final database = sqlite3.open(path);
  try {
    database
      ..execute('CREATE TABLE t(x INTEGER)')
      ..execute('INSERT INTO t VALUES (1)');
  } finally {
    database.close();
  }
  final bytes = File(path).readAsBytesSync();
  dir.deleteSync(recursive: true);
  return bytes;
}

List<int> _xor(List<int> bytes, int offset) {
  final copy = List<int>.of(bytes);
  copy[offset] = copy[offset] ^ 0xFF;
  return copy;
}

int _offsetWhere(
  List<int> bytes,
  bool Function(ResultSet? rows, Object? error) match,
) {
  final dir = Directory.systemTemp.createTempSync('database_bootstrap_seek_');
  try {
    for (var offset = 100; offset < bytes.length; offset += 8) {
      final path = '${dir.path}/candidate.db';
      File(path).writeAsBytesSync(_xor(bytes, offset));
      Database? database;
      ResultSet? rows;
      Object? error;
      try {
        database = sqlite3.open(path, mode: OpenMode.readOnly);
        rows = database.select('PRAGMA quick_check;');
      } on Object catch (caught) {
        error = caught;
      } finally {
        database?.close();
      }
      if (match(rows, error)) {
        return offset;
      }
    }
  } finally {
    dir.deleteSync(recursive: true);
  }
  fail('no corrupted page matched the quick_check condition');
}

void _createDatabase({
  required String path,
  required int userVersion,
  required List<String> names,
}) {
  final database = sqlite3.open(path);
  try {
    database.execute(
      'CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL)',
    );
    for (final name in names) {
      database.execute('INSERT INTO items (name) VALUES (?)', [name]);
    }
    database.userVersion = userVersion;
  } finally {
    database.close();
  }
}

void _expectDatabase({
  required String path,
  required int userVersion,
  required List<String> names,
}) {
  final database = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    final quickCheck = database.select('PRAGMA quick_check;');
    expect(quickCheck, hasLength(1));
    expect(quickCheck.first.values.first, 'ok');

    final version = database.select('PRAGMA user_version;');
    expect(version, hasLength(1));
    expect(version.first.values.first, userVersion);

    final rows = database.select('SELECT name FROM items ORDER BY id');
    expect([for (final row in rows) row.values.first], names);
  } finally {
    database.close();
  }
}

List<String> _namesIn(Directory directory) {
  final names = [
    for (final entity in directory.listSync()) entity.uri.pathSegments.last,
  ]..sort();
  return names;
}

DatabaseBootstrapResult _success(
  Either<DatabaseBootstrapFailure, DatabaseBootstrapResult> result,
) {
  return result.fold(
    (failure) => fail('expected Right but got $failure'),
    (success) => success,
  );
}

void _expectFailure(
  Either<DatabaseBootstrapFailure, DatabaseBootstrapResult> result,
  void Function(DatabaseBootstrapFailure failure) check,
) {
  result.fold((failure) {
    expect(failure, isA<Failure>());
    check(failure);
  }, (success) => fail('expected Left but got $success'));
}

final class _HookCounters {
  int backups = 0;
  int migrations = 0;
  int? migrationFrom;
  int? migrationTo;
  String? migrationPath;

  Future<void> failBackup(Database source, Database dest) async {
    backups += 1;
    throw Exception('backup failed');
  }

  Future<void> migration({
    required String dbPath,
    required int fromVersion,
    required int toVersion,
  }) async {
    migrations += 1;
    migrationFrom = fromVersion;
    migrationTo = toVersion;
    migrationPath = dbPath;
  }
}
