import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;
import 'package:sqlite3/sqlite3.dart';

/// Opens an existing SQLite database for bootstrap inspection.
typedef DatabaseOpenAction = Database Function(String dbPath);

/// Copies [source] into [dest] with the SQLite backup API.
typedef DatabaseBackupAction = Future<void> Function(
  Database source,
  Database dest,
);

/// Schema step invoked after a successful pre-migration backup.
///
/// Runs only when `0 < user_version < targetSchemaVersion`. The bootstrap
/// connection is already closed, so the runner can open [dbPath].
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
  /// [targetSchemaVersion] defaults to [AppDatabase.latestSchemaVersion].
  ///
  /// [openAction] defaults to `OpenMode.readWrite` so SQLite can finish
  /// crash-recovery (hot `-journal` or WAL/`-shm`) before `PRAGMA quick_check`.
  /// [backupAction] defaults to `source.backup(dest).drain<void>()`.
  /// [migrationRunner] is called only after a successful backup.
  /// [clock] provides UTC timestamps when archiving completed backups.
  new({
    this.targetSchemaVersion = AppDatabase.latestSchemaVersion,
    DatabaseBackupAction? backupAction,
    this.migrationRunner,
    DatabaseOpenAction? openAction,
    DateTime Function()? clock,
  }) : backupAction = backupAction ?? _defaultBackup,
       openAction = openAction ?? _defaultOpen,
       _clock = clock ?? DateTime.now;

  /// Path to the active pre-migration backup for [dbPath] and [userVersion].
  static String preMigrationBackupPath(String dbPath, int userVersion) {
    return '$dbPath.pre-migration-v$userVersion';
  }

  /// Path to the pending-migration marker for [dbPath] and [userVersion].
  static String migrationMarkerPath(String dbPath, int userVersion) {
    return '$dbPath.migration-in-progress-v$userVersion';
  }

  /// Schema version this build can open and migrate to.
  final int targetSchemaVersion;

  /// Injected so tests can simulate open errors or custom handles.
  final DatabaseOpenAction openAction;

  /// Injected so tests can fail the copy without touching `app.db`.
  final DatabaseBackupAction backupAction;

  /// Injected transactional migration.
  final DatabaseMigrationRunner? migrationRunner;

  final DateTime Function() _clock;

  static Database _defaultOpen(String dbPath) {
    return sqlite3.open(dbPath, mode: OpenMode.readWrite);
  }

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
    final bool fileExists;
    try {
      fileExists = databaseFile.existsSync();
    } on FileSystemException catch (error) {
      return _openFailed(dbPath, error.toString());
    }
    if (!fileExists) {
      return _missingFile(databaseFile);
    }

    try {
      if (databaseFile.lengthSync() == 0) {
        // An empty 0-byte file reports `quick_check` = ok in SQLite and
        // must not be turned into a database. Reject it without opening.
        return _corrupted(dbPath, 'Database file is empty.');
      }
    } on FileSystemException catch (error) {
      return _openFailed(dbPath, error.toString());
    }

    final Database sourceDb;
    try {
      sourceDb = openAction(dbPath);
    } on SqliteException catch (error) {
      return Left(_classifySqliteError(dbPath, error));
    } on Exception catch (error) {
      return _openFailed(dbPath, error.toString());
    }

    final outcome = await _inspect(sourceDb, dbPath);
    switch (outcome) {
      case _BootstrapFailed(:final failure):
        return Left(failure);
      case _BootstrapReady(:final result):
        return Right(result);
      case _BootstrapNeedsMigration(:final previousVersion, :final backupPath):
        if (migrationRunner == null) {
          return Right(
            DatabaseBootstrapResult(
              previousVersion: previousVersion,
              backupPath: backupPath,
            ),
          );
        }
        final migrationFailure = await _migrationFailure(
          dbPath: dbPath,
          fromVersion: previousVersion,
          toVersion: targetSchemaVersion,
        );
        if (migrationFailure != null) {
          return Left(migrationFailure);
        }
        final archivedPath = await markMigrationSucceeded(
          dbPath: dbPath,
          fromVersion: previousVersion,
        );
        return Right(
          DatabaseBootstrapResult(
            previousVersion: previousVersion,
            backupPath: archivedPath ?? backupPath,
          ),
        );
    }
  }

  /// Archives `pre-migration-v<fromVersion>` with a UTC timestamp and removes
  /// the pending-migration marker once schema migration completes.
  Future<String?> markMigrationSucceeded({
    required String dbPath,
    required int fromVersion,
  }) async {
    final backupPath = preMigrationBackupPath(dbPath, fromVersion);
    final backupFile = File(backupPath);
    String? archivedPath;
    if (backupFile.existsSync()) {
      final stamp = _formatUtcTimestamp(_clock().toUtc());
      var candidate = '$backupPath-$stamp';
      var suffix = 1;
      while (File(candidate).existsSync()) {
        candidate = '$backupPath-$stamp-$suffix';
        suffix++;
      }
      backupFile.renameSync(candidate);
      archivedPath = candidate;
    }
    final markerFile = File(migrationMarkerPath(dbPath, fromVersion));
    if (markerFile.existsSync()) {
      markerFile.deleteSync();
    }
    return archivedPath;
  }

  Either<DatabaseBootstrapFailure, DatabaseBootstrapResult> _missingFile(
    File databaseFile,
  ) {
    final parent = databaseFile.parent;
    try {
      if (!parent.existsSync()) {
        parent.createSync(recursive: true);
      }
    } on FileSystemException catch (error) {
      return _openFailed(databaseFile.path, error.toString());
    }

    return const Right(
      DatabaseBootstrapResult(previousVersion: 0, backupPath: null),
    );
  }

  Future<_InspectOutcome> _inspect(Database sourceDb, String dbPath) async {
    var closeAttempted = false;
    try {
      final outcome = await _inspectBody(sourceDb, dbPath);
      closeAttempted = true;
      try {
        sourceDb.close();
      } on Exception catch (closeError) {
        if (outcome is! _BootstrapFailed) {
          return _BootstrapFailed(
            DatabaseBootstrapFailure.openFailed(
              dbPath: dbPath,
              message: closeError.toString(),
            ),
          );
        }
      }
      return outcome;
    } finally {
      if (!closeAttempted) {
        try {
          sourceDb.close();
        } on Exception {
          // Do not mask an unexpected error escaping _inspectBody.
        }
      }
    }
  }

  Future<_InspectOutcome> _inspectBody(Database sourceDb, String dbPath) async {
    try {
      final quickCheck = _quickCheckFailure(sourceDb, dbPath);
      if (quickCheck != null) {
        return _BootstrapFailed(quickCheck);
      }

      // Lock down writes right after quick_check (which may replay a hot
      // journal or WAL) so subsequent metadata inspection cannot mutate app.db.
      sourceDb.execute('PRAGMA query_only = ON;');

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

      if (userVersion <= 0) {
        return _BootstrapFailed(
          DatabaseBootstrapFailure.corruptedDatabase(
            dbPath: dbPath,
            message:
                'Existing database has invalid PRAGMA user_version '
                '($userVersion).',
          ),
        );
      }

      if (userVersion == targetSchemaVersion) {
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
      return _BootstrapFailed(_classifySqliteError(dbPath, error));
    } on Exception catch (error) {
      return _BootstrapFailed(
        DatabaseBootstrapFailure.openFailed(
          dbPath: dbPath,
          message: error.toString(),
        ),
      );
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
      return _classifySqliteError(dbPath, error);
    } on FormatException catch (error) {
      return DatabaseBootstrapFailure.corruptedDatabase(
        dbPath: dbPath,
        message: error.toString(),
      );
    } on Exception catch (error) {
      return DatabaseBootstrapFailure.openFailed(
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
      return Left(_classifySqliteError(dbPath, error));
    }
  }

  Future<Either<DatabaseBootstrapFailure, String>> _backup({
    required Database source,
    required String dbPath,
    required int userVersion,
  }) async {
    final backupPath = preMigrationBackupPath(dbPath, userVersion);
    final tmpPath = '$backupPath.tmp';
    final markerFile = File(migrationMarkerPath(dbPath, userVersion));

    final bool keepExisting;
    try {
      keepExisting =
          markerFile.existsSync() &&
          _isValidBackup(backupPath, expectedUserVersion: userVersion);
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
      if (!_isValidBackup(tmpPath, expectedUserVersion: userVersion)) {
        _deleteArtifacts(tmpPath);
        return _backupFailure(
          dbPath,
          backupPath,
          'Created backup failed integrity verification.',
        );
      }
      File(tmpPath).renameSync(backupPath);
      markerFile.writeAsStringSync(
        'from=$userVersion\nto=$targetSchemaVersion\n',
      );
      return Right(backupPath);
    } on Exception catch (error) {
      final opened = destination;
      if (opened != null) {
        try {
          opened.close();
        } on Exception {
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

  bool _isValidBackup(
    String candidatePath, {
    required int expectedUserVersion,
  }) {
    final file = File(candidatePath);
    if (!file.existsSync() || file.lengthSync() <= 0) {
      return false;
    }
    Database? candidate;
    try {
      candidate = sqlite3.open(candidatePath, mode: OpenMode.readOnly);
      final quickCheck = candidate.select('PRAGMA quick_check;');
      if (quickCheck.length != 1 ||
          quickCheck.first.values.isEmpty ||
          quickCheck.first.values.first != 'ok') {
        return false;
      }
      final versionRows = candidate.select('PRAGMA user_version;');
      if (versionRows.length != 1 || versionRows.first.values.isEmpty) {
        return false;
      }
      return versionRows.first.values.first == expectedUserVersion;
    } on Object {
      return false;
    } finally {
      try {
        candidate?.close();
      } on Object {
        // Ignore close failures during probe.
      }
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
    } on Object catch (error) {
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

String _formatUtcTimestamp(DateTime utc) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = utc.year.toString().padLeft(4, '0');
  return '$year${two(utc.month)}${two(utc.day)}'
      'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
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

DatabaseBootstrapFailure _classifySqliteError(
  String dbPath,
  SqliteException error,
) {
  return switch (error.resultCode) {
    SqlError.SQLITE_CORRUPT ||
    SqlError.SQLITE_NOTADB => DatabaseBootstrapFailure.corruptedDatabase(
      dbPath: dbPath,
      message: error.toString(),
    ),
    _ => DatabaseBootstrapFailure.openFailed(
      dbPath: dbPath,
      message: error.toString(),
    ),
  };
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
