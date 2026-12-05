import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;
import 'package:sqlite3/sqlite3.dart';
import 'package:trello_clone/core/database/database_bootstrap_failure.dart';

/// Copies [source] into [dest] with the SQLite backup API.
typedef DatabaseBackupAction = Future<void> Function(
  Database source,
  Database dest,
);

/// Schema step invoked after a successful pre-migration backup.
///
/// Runs only when `0 < user_version < targetSchemaVersion`. The read-only
/// bootstrap connection is already closed, so the runner can open [dbPath].
typedef DatabaseMigrationRunner = Future<void> Function({
  required String dbPath,
  required int fromVersion,
  required int toVersion,
});

/// Outcome of [DatabaseBootstrap.prepare].
@immutable
final class DatabaseBootstrapResult {
  /// [previousVersion] is `0` when the database file was missing.
  const new({required this.previousVersion, required this.backupPath});

  /// `PRAGMA user_version` before migration, or `0` for a missing file.
  final int previousVersion;

  /// `dbPath.pre-migration-v<user_version>` when a backup was kept or created.
  final String? backupPath;

  @override
  bool operator ==(Object other) {
    return other is DatabaseBootstrapResult &&
        other.runtimeType == runtimeType &&
        other.previousVersion == previousVersion &&
        other.backupPath == backupPath;
  }

  @override
  int get hashCode => Object.hash(runtimeType, previousVersion, backupPath);

  @override
  String toString() {
    return 'DatabaseBootstrapResult('
        'previousVersion: $previousVersion, backupPath: $backupPath)';
  }
}

/// Integrity check and atomic pre-migration backup, before Drift opens.
///
/// Never deletes or recreates the database file. A missing file does not
/// create an empty database (only a missing parent directory). Copies use
/// the SQLite backup API, not `File.copy`.
final class DatabaseBootstrap {
  /// [targetSchemaVersion] defaults to the initial schema version `1`.
  ///
  /// [backupAction] defaults to `source.backup(dest).drain<void>()`.
  /// [migrationRunner] is called only after a successful backup.
  new({
    this.targetSchemaVersion = 1,
    DatabaseBackupAction? backupAction,
    this.migrationRunner,
  }) : backupAction = backupAction ?? _defaultBackup;

  /// Schema version this build can open and migrate to.
  final int targetSchemaVersion;

  /// Injected so tests can fail the copy without touching `app.db`.
  final DatabaseBackupAction backupAction;

  /// Injected transactional migration. Drift supplies this in production.
  final DatabaseMigrationRunner? migrationRunner;

  static Future<void> _defaultBackup(Database source, Database dest) {
    return source.backup(dest).drain<void>();
  }

  /// Checks [dbPath] and, when needed, writes a pre-migration backup.
  ///
  /// The raw sqlite handle is closed before this future completes.
  Future<Either<DatabaseBootstrapFailure, DatabaseBootstrapResult>> prepare(
    String dbPath,
  ) async {
    final databaseFile = File(dbPath);
    if (!databaseFile.existsSync()) {
      return _missingFile(databaseFile);
    }

    try {
      if (databaseFile.lengthSync() == 0) {
        // Read-only open of a 0-byte file reports `quick_check` = ok and
        // does not turn it into a database. Reject it without opening.
        return _corrupted(dbPath, 'Database file is empty.');
      }
    } on FileSystemException catch (error) {
      return _openFailed(dbPath, error.toString());
    }

    final Database sourceDb;
    try {
      sourceDb = sqlite3.open(dbPath, mode: OpenMode.readOnly);
    } on SqliteException catch (error) {
      return _openFailed(dbPath, error.toString());
    }

    final outcome = await _inspect(sourceDb, dbPath);
    switch (outcome) {
      case _BootstrapFailed(:final failure):
        return Left(failure);
      case _BootstrapReady(:final result):
        return Right(result);
      case _BootstrapNeedsMigration(:final previousVersion, :final backupPath):
        final migrationFailure = await _migrationFailure(
          dbPath: dbPath,
          fromVersion: previousVersion,
          toVersion: targetSchemaVersion,
        );
        if (migrationFailure != null) {
          return Left(migrationFailure);
        }
        return Right(
          DatabaseBootstrapResult(
            previousVersion: previousVersion,
            backupPath: backupPath,
          ),
        );
    }
  }

  Either<DatabaseBootstrapFailure, DatabaseBootstrapResult> _missingFile(
    File databaseFile,
  ) {
    final parent = databaseFile.parent;
    if (!parent.existsSync()) {
      try {
        parent.createSync(recursive: true);
      } on FileSystemException catch (error) {
        return _openFailed(databaseFile.path, error.toString());
      }
    }

    return const Right(
      DatabaseBootstrapResult(previousVersion: 0, backupPath: null),
    );
  }

  Future<_InspectOutcome> _inspect(Database sourceDb, String dbPath) async {
    try {
      final quickCheck = _quickCheckFailure(sourceDb, dbPath);
      if (quickCheck != null) {
        return _BootstrapFailed(quickCheck);
      }

      final versionEither = _readUserVersion(sourceDb, dbPath);
      final int userVersion;
      switch (versionEither) {
        case Left(:final value):
          return _BootstrapFailed(value);
        case Right(:final value):
          userVersion = value;
      }

      if (userVersion > targetSchemaVersion) {
        return _BootstrapFailed(
          DatabaseBootstrapFailure.unsupportedSchemaVersion(
            dbPath: dbPath,
            userVersion: userVersion,
            targetSchemaVersion: targetSchemaVersion,
          ),
        );
      }

      if (userVersion <= 0 || userVersion == targetSchemaVersion) {
        return _BootstrapReady(
          DatabaseBootstrapResult(
            previousVersion: userVersion,
            backupPath: null,
          ),
        );
      }

      final backupEither = await _backup(
        source: sourceDb,
        dbPath: dbPath,
        userVersion: userVersion,
      );
      switch (backupEither) {
        case Left(:final value):
          return _BootstrapFailed(value);
        case Right(:final value):
          return _BootstrapNeedsMigration(
            previousVersion: userVersion,
            backupPath: value,
          );
      }
    } on SqliteException catch (error) {
      return _BootstrapFailed(
        DatabaseBootstrapFailure.corruptedDatabase(
          dbPath: dbPath,
          message: error.toString(),
        ),
      );
    } finally {
      // Release the read-only connection before this method returns.
      // migrationRunner and Drift open the file only after that.
      sourceDb.close();
    }
  }

  DatabaseBootstrapFailure? _quickCheckFailure(
    Database database,
    String dbPath,
  ) {
    try {
      final rows = database.select('PRAGMA quick_check;');
      if (rows.length != 1 || rows.first.values.isEmpty) {
        return DatabaseBootstrapFailure.corruptedDatabase(
          dbPath: dbPath,
          message: 'PRAGMA quick_check returned ${rows.length} rows.',
        );
      }
      final status = rows.first.values.first;
      if (status != 'ok') {
        return DatabaseBootstrapFailure.corruptedDatabase(
          dbPath: dbPath,
          message: 'PRAGMA quick_check returned $status.',
        );
      }
      return null;
    } on SqliteException catch (error) {
      return DatabaseBootstrapFailure.corruptedDatabase(
        dbPath: dbPath,
        message: error.toString(),
      );
    }
  }

  Either<DatabaseBootstrapFailure, int> _readUserVersion(
    Database database,
    String dbPath,
  ) {
    try {
      final rows = database.select('PRAGMA user_version;');
      if (rows.length != 1 || rows.first.values.isEmpty) {
        return _corrupted(
          dbPath,
          'PRAGMA user_version did not return a single value.',
        );
      }
      final value = rows.first.values.first;
      if (value is! int) {
        return _corrupted(dbPath, 'PRAGMA user_version returned $value.');
      }
      return Right(value);
    } on SqliteException catch (error) {
      return _corrupted(dbPath, error.toString());
    }
  }

  Future<Either<DatabaseBootstrapFailure, String>> _backup({
    required Database source,
    required String dbPath,
    required int userVersion,
  }) async {
    final backupPath = '$dbPath.pre-migration-v$userVersion';
    final tmpPath = '$backupPath.tmp';
    final backupFile = File(backupPath);

    final bool keepExisting;
    try {
      keepExisting = backupFile.existsSync() && backupFile.lengthSync() > 0;
    } on FileSystemException catch (error) {
      return _backupFailure(dbPath, backupPath, error);
    }

    if (keepExisting) {
      try {
        _deleteArtifacts(tmpPath);
      } on FileSystemException catch (error) {
        return _backupFailure(dbPath, backupPath, error);
      }
      return Right(backupPath);
    }

    // SQLite backup API, not File.copy: a file copy can tear a WAL snapshot.
    Database? destination;
    try {
      _deleteArtifacts(tmpPath);
      destination = sqlite3.open(tmpPath);
      await backupAction(source, destination);
      destination.close();
      destination = null;
      File(tmpPath).renameSync(backupPath);
      return Right(backupPath);
    } on Exception catch (error) {
      final opened = destination;
      if (opened != null) {
        try {
          opened.close();
        } on SqliteException {
          // Closing must not hide the backup error returned below.
        }
      }
      Object? cleanupError;
      try {
        _deleteArtifacts(tmpPath);
      } on FileSystemException catch (deleteError) {
        cleanupError = deleteError;
      }
      final details = cleanupError == null
          ? error.toString()
          : '$error $cleanupError';
      return _backupFailure(dbPath, backupPath, details);
    }
  }

  Future<DatabaseBootstrapFailure?> _migrationFailure({
    required String dbPath,
    required int fromVersion,
    required int toVersion,
  }) async {
    final runner = migrationRunner;
    if (runner == null) {
      return null;
    }

    try {
      await runner(
        dbPath: dbPath,
        fromVersion: fromVersion,
        toVersion: toVersion,
      );
    } on Exception catch (error) {
      return DatabaseBootstrapFailure.migrationFailed(
        dbPath: dbPath,
        fromVersion: fromVersion,
        toVersion: toVersion,
        message: error.toString(),
      );
    }
    return null;
  }

  void _deleteArtifacts(String tmpPath) {
    for (final path in <String>[
      tmpPath,
      '$tmpPath-journal',
      '$tmpPath-wal',
      '$tmpPath-shm',
    ]) {
      final file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
  }
}

Either<DatabaseBootstrapFailure, T> _corrupted<T>(
  String dbPath,
  String message,
) {
  return Left(
    DatabaseBootstrapFailure.corruptedDatabase(
      dbPath: dbPath,
      message: message,
    ),
  );
}

Either<DatabaseBootstrapFailure, DatabaseBootstrapResult> _openFailed(
  String dbPath,
  String message,
) {
  return Left(
    DatabaseBootstrapFailure.openFailed(dbPath: dbPath, message: message),
  );
}

Either<DatabaseBootstrapFailure, String> _backupFailure(
  String dbPath,
  String backupPath,
  Object error,
) {
  return Left(
    DatabaseBootstrapFailure.backupFailed(
      dbPath: dbPath,
      backupPath: backupPath,
      message: error.toString(),
    ),
  );
}

sealed class _InspectOutcome {
  const new();
}

final class _BootstrapFailed extends _InspectOutcome {
  const new(this.failure);

  final DatabaseBootstrapFailure failure;
}

final class _BootstrapReady extends _InspectOutcome {
  const new(this.result);

  final DatabaseBootstrapResult result;
}

final class _BootstrapNeedsMigration extends _InspectOutcome {
  const new({required this.previousVersion, required this.backupPath});

  final int previousVersion;
  final String backupPath;
}
