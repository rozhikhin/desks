import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:trello_clone/core/database/database_bootstrap.dart';
import 'package:trello_clone/core/database/database_bootstrap_failure.dart';
import 'package:trello_clone/core/domain/failure.dart';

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
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
      );

      expect(success.previousVersion, 1);
      expect(success.backupPath, isNull);
      expect(hooks.backups, 0);
      expect(hooks.migrations, 0);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(_namesIn(tempDir), ['app.db']);
      _expectDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
    });

    test('Scenario: существующая база с user_version 0 — '
        'Right без резервной копии', () async {
      _createDatabase(path: dbPath, userVersion: 0, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          targetSchemaVersion: 2,
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
      );

      expect(success.previousVersion, 0);
      expect(success.backupPath, isNull);
      expect(hooks.backups, 0);
      expect(hooks.migrations, 0);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(_namesIn(tempDir), ['app.db']);
    });

    test('Scenario: повреждённый файл (мусорные байты) — '
        'corruptedDatabase, байты app.db не меняются', () async {
      final original = List<int>.generate(32, (index) => index + 1);
      File(dbPath).writeAsBytesSync(original);

      _expectFailure(
        await DatabaseBootstrap(targetSchemaVersion: 2).prepare(dbPath),
        (failure) {
          expect(failure, isA<DatabaseCorrupted>());
          expect((failure as DatabaseCorrupted).dbPath, dbPath);
        },
      );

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

    test('Scenario: апгрейд user_version 1 → targetSchemaVersion 2 — '
        'копия pre-migration-v1 хранит исходные данные, .tmp нет', () async {
      const original = ['alpha', 'beta'];
      _createDatabase(path: dbPath, userVersion: 1, names: original);
      final backupPath = '$dbPath.pre-migration-v1';
      final seen = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          targetSchemaVersion: 2,
          migrationRunner:
              ({
                required dbPath,
                required fromVersion,
                required toVersion,
              }) async {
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
      expect(success.backupPath, backupPath);
      expect(seen.migrations, 1);
      expect(seen.migrationFrom, 1);
      expect(seen.migrationTo, 2);
      expect(seen.migrationPath, dbPath);
      expect(File('$backupPath.tmp').existsSync(), isFalse);
      expect(_namesIn(tempDir), ['app.db', 'app.db.pre-migration-v1']);
      _expectDatabase(path: backupPath, userVersion: 1, names: original);
      _expectDatabase(
        path: dbPath,
        userVersion: 2,
        names: const ['alpha', 'beta', 'migrated'],
      );
    });

    test('Scenario: повторный апгрейд не перезаписывает непустой '
        'pre-migration-v1 и удаляет старый .tmp', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      final backupPath = '$dbPath.pre-migration-v1';
      final tmpPath = '$backupPath.tmp';
      const sentinel = [9, 8, 7, 6, 5, 4, 3];
      File(backupPath).writeAsBytesSync(sentinel);
      File(tmpPath).writeAsBytesSync(const [1, 2, 3]);
      final hooks = _HookCounters();

      final success = _success(
        await DatabaseBootstrap(
          targetSchemaVersion: 2,
          backupAction: hooks.failBackup,
          migrationRunner: hooks.migration,
        ).prepare(dbPath),
      );

      expect(success.previousVersion, 1);
      expect(success.backupPath, backupPath);
      expect(hooks.backups, 0);
      expect(hooks.migrations, 1);
      expect(hooks.migrationFrom, 1);
      expect(hooks.migrationTo, 2);
      expect(hooks.migrationPath, dbPath);
      expect(File(backupPath).readAsBytesSync(), sentinel);
      expect(File(tmpPath).existsSync(), isFalse);
      expect(File(dbPath).readAsBytesSync(), before);
      expect(_namesIn(tempDir), ['app.db', 'app.db.pre-migration-v1']);
    });

    test('Scenario: сбой backupAction — backupFailed, .tmp удалён, '
        'миграция не запускается, байты app.db не меняются', () async {
      _createDatabase(path: dbPath, userVersion: 1, names: const ['alpha']);
      final before = File(dbPath).readAsBytesSync();
      final hooks = _HookCounters();

      _expectFailure(
        await DatabaseBootstrap(
          targetSchemaVersion: 2,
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

    test('Scenario: сбой migrationRunner — migrationFailed, '
        'pre-migration-v1 остаётся на месте', () async {
      const original = ['alpha', 'beta'];
      _createDatabase(path: dbPath, userVersion: 1, names: original);
      final before = File(dbPath).readAsBytesSync();
      final backupPath = '$dbPath.pre-migration-v1';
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
                throw Exception('migration failed');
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
      expect(_namesIn(tempDir), ['app.db', 'app.db.pre-migration-v1']);
    });

    test('Scenario: user_version больше targetSchemaVersion — '
        'unsupportedSchemaVersion, app.db не меняется', () async {
      _createDatabase(path: dbPath, userVersion: 2, names: const ['alpha']);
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
          expect(unsupported.userVersion, 2);
          expect(unsupported.targetSchemaVersion, 1);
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
            targetSchemaVersion: 2,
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
  });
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
