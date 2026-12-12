import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_filename_policy.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/i_backup_executor.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

/// Copies [source] into [dest] using the SQLite Online Backup API.
typedef SqliteOnlineBackupAction = Future<void> Function(
  Database source,
  Database dest,
);

/// Executes consistent SQLite database backups via the SQLite Online Backup API
/// outside the UI isolate (`Isolate.run`), verifies integrity with
/// `PRAGMA quick_check`, atomically renames the `.tmp` snapshot, and prunes
/// expired backups strictly after success.
final class SqliteBackupExecutor implements IBackupExecutor {
  /// `dbPath` is the absolute path to `app.db`.
  ///
  /// When `backupAction` is omitted, backup execution runs in a background
  /// isolate via `Isolate.run`. Tests may inject `backupAction` to simulate
  /// copy failures deterministically.
  new({
    required this._dbPath,
    BackupFilenamePolicy? policy,
    DateTime Function()? clock,
    this._logger = const AppLogger.noop(),
    this._backupAction,
  }) : _policy =
           policy ??
           const BackupFilenamePolicy(
             prefix: kReleaseMode
                 ? BackupFilenamePolicy.releasePrefix
                 : BackupFilenamePolicy.devPrefix,
           ),
       _clock = clock ?? DateTime.now;

  final String _dbPath;
  final BackupFilenamePolicy _policy;
  final DateTime Function() _clock;
  final AppLogger _logger;
  final SqliteOnlineBackupAction? _backupAction;

  @override
  Future<Either<BackupFailure, BackupResult>> executeBackup({
    required BackupDirectoryPath directoryPath,
    required RetentionDays retentionDays,
  }) async {
    final targetDirPath = directoryPath.getOrCrash();
    final keepDays = retentionDays.getOrCrash();
    final nowUtc = _clock().toUtc();
    final prefix = _policy.prefix;
    final dbPath = _dbPath;

    final _BackupOutcome outcome;
    try {
      final customAction = _backupAction;
      if (customAction != null) {
        outcome = await _runBackupJob(
          dbPath: dbPath,
          targetDirPath: targetDirPath,
          prefix: prefix,
          nowUtcMillis: nowUtc.millisecondsSinceEpoch,
          retentionDays: keepDays,
          backupAction: customAction,
        );
      } else {
        outcome = await Isolate.run(
          () => _runBackupJob(
            dbPath: dbPath,
            targetDirPath: targetDirPath,
            prefix: prefix,
            nowUtcMillis: nowUtc.millisecondsSinceEpoch,
            retentionDays: keepDays,
          ),
        );
      }
    } on Object catch (error, stackTrace) {
      _logger.error('Unexpected backup isolate failure', error, stackTrace);
      return const Left(BackupFailure.backupFailed());
    }

    outcome.warnings.forEach(_logger.warning);

    final failureKind = outcome.failureKind;
    if (failureKind != null) {
      _logger.error(
        'Database backup failed ($failureKind): ${outcome.errorMessage ?? ''}',
      );
      return switch (failureKind) {
        _BackupFailureKind.directoryNotAccessible => const Left(
          BackupFailure.directoryNotAccessible(),
        ),
        _BackupFailureKind.backupFailed => const Left(
          BackupFailure.backupFailed(),
        ),
      };
    }

    _logger.info(
      'Database backup created: ${outcome.backupFilePath} '
      '(pruned: ${outcome.deletedExpiredCount}, '
      'failedDeletes: ${outcome.failedDeleteCount})',
    );
    return Right(
      BackupResult(
        backupFilePath: outcome.backupFilePath!,
        createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
          outcome.createdAtUtcMillis!,
          isUtc: true,
        ),
        deletedExpiredCount: outcome.deletedExpiredCount,
        failedDeleteCount: outcome.failedDeleteCount,
      ),
    );
  }
}

/// Fallback executor used when no on-disk `dbPath` exists
/// (e.g. in-memory tests).
final class UnconfiguredBackupExecutor implements IBackupExecutor {
  /// Always reports [BackupFailure.backupFailed].
  const new();

  @override
  Future<Either<BackupFailure, BackupResult>> executeBackup({
    required BackupDirectoryPath directoryPath,
    required RetentionDays retentionDays,
  }) async {
    return const Left(BackupFailure.backupFailed());
  }
}

enum _BackupFailureKind { directoryNotAccessible, backupFailed }

final class _BackupOutcome {
  const new success({
    required this.backupFilePath,
    required this.createdAtUtcMillis,
    required this.deletedExpiredCount,
    required this.failedDeleteCount,
    required this.warnings,
  }) : failureKind = null,
       errorMessage = null;

  const new failure({required this.failureKind, required this.errorMessage})
    : backupFilePath = null,
      createdAtUtcMillis = null,
      deletedExpiredCount = 0,
      failedDeleteCount = 0,
      warnings = const <String>[];

  final _BackupFailureKind? failureKind;
  final String? errorMessage;
  final String? backupFilePath;
  final int? createdAtUtcMillis;
  final int deletedExpiredCount;
  final int failedDeleteCount;
  final List<String> warnings;
}

Future<_BackupOutcome> _runBackupJob({
  required String dbPath,
  required String targetDirPath,
  required String prefix,
  required int nowUtcMillis,
  required int retentionDays,
  SqliteOnlineBackupAction? backupAction,
}) async {
  final sourceFile = File(dbPath);
  try {
    if (!sourceFile.existsSync() || sourceFile.lengthSync() <= 0) {
      return _BackupOutcome.failure(
        failureKind: _BackupFailureKind.backupFailed,
        errorMessage: 'Source database does not exist or is empty: $dbPath',
      );
    }
  } on FileSystemException catch (error) {
    return _BackupOutcome.failure(
      failureKind: _BackupFailureKind.backupFailed,
      errorMessage: 'Cannot inspect source database: $error',
    );
  }

  final warnings = <String>[];
  final Directory targetDir;
  final createdDirs = <String>[];
  try {
    final entityType = FileSystemEntity.typeSync(targetDirPath);
    if (entityType == FileSystemEntityType.file) {
      return _BackupOutcome.failure(
        failureKind: _BackupFailureKind.directoryNotAccessible,
        errorMessage: 'Target path is a regular file: $targetDirPath',
      );
    }
    targetDir = Directory(targetDirPath);
    if (!targetDir.existsSync()) {
      var cursor = targetDir;
      while (!cursor.existsSync()) {
        createdDirs.add(cursor.path);
        final parent = cursor.parent;
        if (parent.path == cursor.path) {
          break;
        }
        cursor = parent;
      }
      targetDir.createSync(recursive: true);
      for (final createdPath in createdDirs.reversed) {
        _applyPosixModeBestEffort(createdPath, '700', warnings);
      }
    }
  } on FileSystemException catch (error) {
    return _BackupOutcome.failure(
      failureKind: _BackupFailureKind.directoryNotAccessible,
      errorMessage: 'Cannot open or create backup directory: $error',
    );
  }

  final nowUtc = DateTime.fromMillisecondsSinceEpoch(nowUtcMillis, isUtc: true);
  final policy = BackupFilenamePolicy(prefix: prefix);
  final runNonce = Random.secure().nextInt(0x7fffffff).toRadixString(16);

  late final String targetFilename;
  late final String targetPath;
  late final String tmpPath;
  try {
    var collisionIndex = 0;
    while (true) {
      final candidateName = policy.formatFilename(
        nowUtc,
        collisionIndex: collisionIndex,
      );
      final candidatePath = path.join(targetDir.path, candidateName);
      final candidateTmp = '$candidatePath.$pid.$runNonce.tmp';
      if (!File(candidatePath).existsSync() &&
          !File(candidateTmp).existsSync()) {
        targetFilename = candidateName;
        targetPath = candidatePath;
        tmpPath = candidateTmp;
        break;
      }
      collisionIndex++;
    }
  } on FileSystemException catch (error) {
    return _BackupOutcome.failure(
      failureKind: _BackupFailureKind.directoryNotAccessible,
      errorMessage: 'Cannot scan target path for collision avoidance: $error',
    );
  }

  Database? destination;
  Database? source;
  try {
    File(tmpPath).createSync(exclusive: true);
    _applyPosixModeBestEffort(tmpPath, '600', warnings);
    destination = sqlite3.open(tmpPath);
  } on FileSystemException catch (error) {
    _deleteTmpArtifactsQuietly(tmpPath);
    return _BackupOutcome.failure(
      failureKind: _isDirectoryAccessFsError(error)
          ? _BackupFailureKind.directoryNotAccessible
          : _BackupFailureKind.backupFailed,
      errorMessage: 'Cannot create temporary backup file: $error',
    );
  } on SqliteException catch (error) {
    _deleteTmpArtifactsQuietly(tmpPath);
    return _BackupOutcome.failure(
      failureKind: _isDirectoryAccessSqliteError(error.resultCode)
          ? _BackupFailureKind.directoryNotAccessible
          : _BackupFailureKind.backupFailed,
      errorMessage: 'Cannot create temporary backup file: $error',
    );
  } on Object catch (error) {
    _deleteTmpArtifactsQuietly(tmpPath);
    return _BackupOutcome.failure(
      failureKind: _BackupFailureKind.directoryNotAccessible,
      errorMessage: 'Cannot open temporary backup file: $error',
    );
  }

  try {
    source = sqlite3.open(dbPath, mode: OpenMode.readOnly)
      ..execute('PRAGMA busy_timeout = 5000;');

    final copy = backupAction ?? _defaultBackup;
    await copy(source, destination);

    destination.close();
    destination = null;
    source.close();
    source = null;

    if (!_verifyQuickCheck(tmpPath)) {
      _deleteTmpArtifactsQuietly(tmpPath);
      return const _BackupOutcome.failure(
        failureKind: _BackupFailureKind.backupFailed,
        errorMessage: 'Temporary backup failed PRAGMA quick_check.',
      );
    }

    File(tmpPath).renameSync(targetPath);
  } on FileSystemException catch (error) {
    _closeQuietly(destination);
    _closeQuietly(source);
    _deleteTmpArtifactsQuietly(tmpPath);
    return _BackupOutcome.failure(
      failureKind: _isDirectoryAccessFsError(error)
          ? _BackupFailureKind.directoryNotAccessible
          : _BackupFailureKind.backupFailed,
      errorMessage: 'Filesystem error during backup finalization: $error',
    );
  } on Object catch (error) {
    _closeQuietly(destination);
    _closeQuietly(source);
    _deleteTmpArtifactsQuietly(tmpPath);
    return _BackupOutcome.failure(
      failureKind: _BackupFailureKind.backupFailed,
      errorMessage: 'SQLite backup failed: $error',
    );
  }

  // Retention cleanup runs strictly AFTER the new verified backup is in place.
  var deletedCount = 0;
  var failedDeleteCount = 0;
  try {
    final filenames = <String>[];
    for (final entity in targetDir.listSync(followLinks: false)) {
      if (entity is File) {
        filenames.add(path.basename(entity.path));
      }
    }
    final expired = policy.findExpiredFilenames(
      filenames: filenames,
      nowUtc: nowUtc,
      retentionDays: retentionDays,
      excludeFilename: targetFilename,
    );
    for (final oldFilename in expired) {
      final oldFile = File(path.join(targetDir.path, oldFilename));
      try {
        oldFile.deleteSync();
        deletedCount++;
      } on FileSystemException catch (error) {
        failedDeleteCount++;
        warnings.add('Failed to delete expired backup $oldFilename: $error');
      }
    }
  } on FileSystemException catch (error) {
    failedDeleteCount++;
    warnings.add('Failed to scan directory for expired backups: $error');
  }

  return _BackupOutcome.success(
    backupFilePath: targetPath,
    createdAtUtcMillis: nowUtc.millisecondsSinceEpoch,
    deletedExpiredCount: deletedCount,
    failedDeleteCount: failedDeleteCount,
    warnings: warnings,
  );
}

Future<void> _defaultBackup(Database source, Database dest) {
  return source.backup(dest).drain<void>();
}

bool _verifyQuickCheck(String candidatePath) {
  final file = File(candidatePath);
  if (!file.existsSync() || file.lengthSync() <= 0) {
    return false;
  }
  Database? handle;
  try {
    handle = sqlite3.open(candidatePath, mode: OpenMode.readOnly);
    final rows = handle.select('PRAGMA quick_check;');
    return rows.length == 1 &&
        rows.first.values.isNotEmpty &&
        rows.first.values.first == 'ok';
  } on Object {
    return false;
  } finally {
    _closeQuietly(handle);
  }
}

bool _isDirectoryAccessSqliteError(int resultCode) {
  return resultCode == SqlError.SQLITE_CANTOPEN ||
      resultCode == SqlError.SQLITE_PERM ||
      resultCode == SqlError.SQLITE_READONLY;
}

bool _isDirectoryAccessFsError(FileSystemException error) {
  final code = error.osError?.errorCode;
  return code == 1 || // EPERM
      code == 2 || // ENOENT
      code == 13 || // EACCES
      code == 20 || // ENOTDIR
      code == 30; // EROFS
}

void _applyPosixModeBestEffort(
  String targetPath,
  String mode,
  List<String> warnings,
) {
  if (!Platform.isLinux) {
    return;
  }
  try {
    final result = Process.runSync('chmod', <String>[mode, targetPath]);
    if (result.exitCode != 0) {
      final stderrText = result.stderr.toString().trim();
      warnings.add(
        'Could not set mode $mode on $targetPath (exit ${result.exitCode}): '
        '$stderrText',
      );
    }
  } on Object catch (error) {
    warnings.add('Could not set mode $mode on $targetPath: $error');
  }
}

void _closeQuietly(Database? db) {
  if (db == null) {
    return;
  }
  try {
    db.close();
  } on Object {
    // Do not mask primary failure during cleanup.
  }
}

void _deleteTmpArtifactsQuietly(String tmpPath) {
  for (final artifact in <String>[
    tmpPath,
    '$tmpPath-journal',
    '$tmpPath-wal',
    '$tmpPath-shm',
  ]) {
    try {
      final file = File(artifact);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } on Object {
      // Ignore cleanup errors to preserve primary failure.
    }
  }
}
