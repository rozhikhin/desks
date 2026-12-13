import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/i_backup_restorer.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:drift/native.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

/// Copies [source] into [dest] using the SQLite Online Backup API.
typedef SqliteRestoreBackupAction = Future<void> Function(
  Database source,
  Database dest,
);

/// Callback invoked after staging and safety backup are complete to swap
/// `stagedPath` into `dbPath` and reload the running application.
typedef RestoreSwapAndReloadCallback = Future<bool> Function({
  required String dbPath,
  required String restoredFileName,
  required void Function() swapOnDisk,
  required void Function() rollbackOnDisk,
});

/// Optional hook for migrating a staged older snapshot to the latest schema.
typedef StagedDatabaseMigrator = Future<void> Function(String stagedPath);

/// Verifies a SQLite backup file in a background isolate, copies it via the
/// SQLite Online Backup API into a staged file, migrates older schemas (`v1`,
/// `v2`, `v3`, `v4`, `v5`), creates a safety copy of the existing `app.db`, and
/// atomically swaps and reloads.
final class SqliteBackupRestorer implements IBackupRestorer {
  /// `dbPath` is the active `app.db` path.
  new({
    required this._dbPath,
    int? targetSchemaVersion,
    DateTime Function()? clock,
    this._logger = const AppLogger.noop(),
    this._backupAction,
    this._migrateStagedDatabase,
    this._swapAndReload,
  }) : _targetSchemaVersion =
           targetSchemaVersion ?? AppDatabase.latestSchemaVersion,
       _clock = clock ?? DateTime.now;

  final String _dbPath;
  final int _targetSchemaVersion;
  final DateTime Function() _clock;
  final AppLogger _logger;
  final SqliteRestoreBackupAction? _backupAction;
  final StagedDatabaseMigrator? _migrateStagedDatabase;
  final RestoreSwapAndReloadCallback? _swapAndReload;

  @override
  Future<Either<BackupFailure, RestoreResult>> restoreBackup({
    required BackupFilePath backupFilePath,
  }) async {
    final sourcePath = backupFilePath.getOrCrash();
    final dbPath = _dbPath;

    final warnings = <String>[];
    final nowUtc = _clock().toUtc();
    final _StageOutcome staged;
    try {
      final customAction = _backupAction;
      if (customAction != null) {
        staged = await _prepareStagedBackup(
          sourcePath: sourcePath,
          dbPath: dbPath,
          targetSchemaVersion: _targetSchemaVersion,
          backupAction: customAction,
        );
      } else {
        staged = await _prepareStagedBackupInIsolate(
          sourcePath: sourcePath,
          dbPath: dbPath,
          targetSchemaVersion: _targetSchemaVersion,
        );
      }
    } on Object catch (error, stackTrace) {
      _logger.error(
        'Unexpected restore staging isolate error',
        error,
        stackTrace,
      );
      return const Left(BackupFailure.restoreFailed());
    }

    warnings.addAll(staged.warnings);

    final failureKind = staged.failureKind;
    if (failureKind != null) {
      _emitWarnings(warnings);
      _logger.error(
        'Restore pre-flight failed ($failureKind): '
        '${staged.errorMessage ?? ''}',
      );
      return Left(_mapFailureKind(failureKind));
    }

    final stagedPath = staged.stagedPath!;
    final backupSchemaVersion = staged.sourceSchemaVersion!;
    var finalSchemaVersion = backupSchemaVersion;
    var migrated = false;

    if (backupSchemaVersion < _targetSchemaVersion) {
      try {
        final migrate = _migrateStagedDatabase ?? _defaultMigrateStagedDatabase;
        await migrate(stagedPath);
        _deleteSidecarsQuietly(stagedPath);

        final verification = await _verifyMigratedStagedInIsolate(
          stagedPath: stagedPath,
          expectedSchemaVersion: _targetSchemaVersion,
        );
        if (verification != null) {
          _deleteFileAndSidecarsQuietly(stagedPath);
          _emitWarnings(warnings);
          _logger.error('Migrated staged backup invalid: $verification');
          return const Left(BackupFailure.restoreFailed());
        }
        finalSchemaVersion = _targetSchemaVersion;
        migrated = true;
      } on Object catch (error, stackTrace) {
        _deleteFileAndSidecarsQuietly(stagedPath);
        _emitWarnings(warnings);
        _logger.error('Failed to migrate staged backup', error, stackTrace);
        return const Left(BackupFailure.restoreFailed());
      }
    }

    final _SafetyBackupOutcome safety;
    try {
      final nowMillis = nowUtc.millisecondsSinceEpoch;
      final customAction = _backupAction;
      if (customAction != null) {
        safety = await _createSafetyBackup(
          dbPath: dbPath,
          nowUtcMillis: nowMillis,
          backupAction: customAction,
        );
      } else {
        safety = await _createSafetyBackupInIsolate(
          dbPath: dbPath,
          nowUtcMillis: nowMillis,
        );
      }
    } on Object catch (error, stackTrace) {
      _deleteFileAndSidecarsQuietly(stagedPath);
      _emitWarnings(warnings);
      _logger.error('Safety backup isolate failed', error, stackTrace);
      return const Left(BackupFailure.restoreFailed());
    }

    warnings.addAll(safety.warnings);
    if (!safety.succeeded) {
      _deleteFileAndSidecarsQuietly(stagedPath);
      _emitWarnings(warnings);
      _logger.error(
        'Failed to create pre-restore safety backup: '
        '${safety.errorMessage ?? ''}',
      );
      return const Left(BackupFailure.restoreFailed());
    }

    final safetyPath = safety.safetyBackupPath;
    final restoredFileName = path.basename(sourcePath);

    void swapOnDisk() {
      _swapStagedIntoDb(
        stagedPath: stagedPath,
        dbPath: dbPath,
        warnings: warnings,
      );
    }

    void rollbackOnDisk() {
      _rollbackFromSafetyBackup(
        safetyPath: safetyPath,
        dbPath: dbPath,
        warnings: warnings,
      );
    }

    var swapSucceeded = false;
    try {
      final swapAndReload = _swapAndReload;
      if (swapAndReload != null) {
        swapSucceeded = await swapAndReload(
          dbPath: dbPath,
          restoredFileName: restoredFileName,
          swapOnDisk: swapOnDisk,
          rollbackOnDisk: rollbackOnDisk,
        );
      } else {
        swapOnDisk();
        swapSucceeded = true;
      }
    } on Object catch (error, stackTrace) {
      _logger.error('Database swap failed', error, stackTrace);
      try {
        rollbackOnDisk();
      } on Object catch (rollbackError, rollbackStack) {
        _logger.error(
          'Rollback after direct swap failure failed',
          rollbackError,
          rollbackStack,
        );
      }
      swapSucceeded = false;
    }

    _deleteFileAndSidecarsQuietly(stagedPath);
    _emitWarnings(warnings);

    if (!swapSucceeded) {
      return const Left(BackupFailure.restoreFailed());
    }

    _logger.info(
      'Database restored from $sourcePath '
      '(schema v$backupSchemaVersion -> v$finalSchemaVersion, '
      'safetyBackup: ${safetyPath ?? 'none'})',
    );
    return Right(
      RestoreResult(
        sourceFilePath: sourcePath,
        restoredSchemaVersion: finalSchemaVersion,
        migrated: migrated,
        safetyBackupPath: safetyPath,
      ),
    );
  }

  void _emitWarnings(List<String> warnings) {
    warnings.forEach(_logger.warning);
  }
}

const List<String> _sqliteSidecarSuffixes = <String>[
  '-journal',
  '-wal',
  '-shm',
];

enum _RestoreFailureKind {
  cannotRestoreFromActiveDatabase,
  restoreFileNotFound,
  restoreFileNotAccessible,
  invalidBackupFile,
  unsupportedBackupSchemaVersion,
  restoreFailed,
}

BackupFailure _mapFailureKind(_RestoreFailureKind kind) {
  return switch (kind) {
    _RestoreFailureKind.cannotRestoreFromActiveDatabase =>
      const BackupFailure.cannotRestoreFromActiveDatabase(),
    _RestoreFailureKind.restoreFileNotFound =>
      const BackupFailure.restoreFileNotFound(),
    _RestoreFailureKind.restoreFileNotAccessible =>
      const BackupFailure.restoreFileNotAccessible(),
    _RestoreFailureKind.invalidBackupFile =>
      const BackupFailure.invalidBackupFile(),
    _RestoreFailureKind.unsupportedBackupSchemaVersion =>
      const BackupFailure.unsupportedBackupSchemaVersion(),
    _RestoreFailureKind.restoreFailed => const BackupFailure.restoreFailed(),
  };
}

final class _StageOutcome {
  const new success({
    required this.stagedPath,
    required this.sourceSchemaVersion,
    required this.warnings,
  }) : failureKind = null,
       errorMessage = null;

  const new failure({
    required this.failureKind,
    required this.errorMessage,
    this.warnings = const <String>[],
  }) : stagedPath = null,
       sourceSchemaVersion = null;

  final _RestoreFailureKind? failureKind;
  final String? errorMessage;
  final String? stagedPath;
  final int? sourceSchemaVersion;
  final List<String> warnings;
}

final class _SafetyBackupOutcome {
  const new success({required this.safetyBackupPath, required this.warnings})
    : succeeded = true,
      errorMessage = null;

  const new failure({
    required this.errorMessage,
    this.warnings = const <String>[],
  }) : succeeded = false,
       safetyBackupPath = null;

  final bool succeeded;
  final String? safetyBackupPath;
  final String? errorMessage;
  final List<String> warnings;
}

bool _isSameFileOrHardlink(String candidatePath, String dbPath) {
  final canonicalCandidate = _resolveCanonicalPath(candidatePath);
  final canonicalDb = _resolveCanonicalPath(dbPath);
  if (canonicalCandidate == canonicalDb) {
    return true;
  }
  if (!Platform.isLinux) {
    return false;
  }
  try {
    if (!File(candidatePath).existsSync() || !File(dbPath).existsSync()) {
      return false;
    }
    final result = Process.runSync('stat', <String>[
      '-L',
      '-c',
      '%d:%i',
      '--',
      candidatePath,
      dbPath,
    ]);
    if (result.exitCode != 0) {
      return false;
    }
    final lines = result.stdout
        .toString()
        .trim()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return lines.length == 2 && lines[0] == lines[1];
  } on Object {
    return false;
  }
}

String _resolveCanonicalPath(String rawPath) {
  final normalized = path.canonicalize(rawPath);
  try {
    return File(normalized).resolveSymbolicLinksSync();
  } on Object {
    return normalized;
  }
}

Future<_StageOutcome> _prepareStagedBackupInIsolate({
  required String sourcePath,
  required String dbPath,
  required int targetSchemaVersion,
}) {
  return Isolate.run(
    () => _prepareStagedBackup(
      sourcePath: sourcePath,
      dbPath: dbPath,
      targetSchemaVersion: targetSchemaVersion,
    ),
  );
}

Future<String?> _verifyMigratedStagedInIsolate({
  required String stagedPath,
  required int expectedSchemaVersion,
}) {
  return Isolate.run(
    () => _verifyMigratedStaged(
      stagedPath: stagedPath,
      expectedSchemaVersion: expectedSchemaVersion,
    ),
  );
}

Future<_SafetyBackupOutcome> _createSafetyBackupInIsolate({
  required String dbPath,
  required int nowUtcMillis,
}) {
  return Isolate.run(
    () => _createSafetyBackup(dbPath: dbPath, nowUtcMillis: nowUtcMillis),
  );
}

Future<_StageOutcome> _prepareStagedBackup({
  required String sourcePath,
  required String dbPath,
  required int targetSchemaVersion,
  SqliteRestoreBackupAction? backupAction,
}) async {
  final warnings = <String>[];
  if (_isSameFileOrHardlink(sourcePath, dbPath)) {
    return const _StageOutcome.failure(
      failureKind: _RestoreFailureKind.cannotRestoreFromActiveDatabase,
      errorMessage: 'Restore source points to the active app.db file.',
    );
  }
  try {
    final entityType = FileSystemEntity.typeSync(sourcePath);
    if (entityType == FileSystemEntityType.notFound) {
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.restoreFileNotFound,
        errorMessage: 'Backup file does not exist: $sourcePath',
      );
    }
    if (entityType != FileSystemEntityType.file) {
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.restoreFileNotAccessible,
        errorMessage: 'Backup path is not a regular file: $sourcePath',
      );
    }
  } on FileSystemException catch (error) {
    return _StageOutcome.failure(
      failureKind: _isPermissionOrMissingFsError(error)
          ? _RestoreFailureKind.restoreFileNotAccessible
          : _RestoreFailureKind.restoreFailed,
      errorMessage: 'Cannot stat backup file: $error',
    );
  }

  final sourceFile = File(sourcePath);
  try {
    if (sourceFile.lengthSync() <= 0) {
      return const _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage: 'Backup file is empty (0 bytes).',
      );
    }
  } on FileSystemException catch (error) {
    return _StageOutcome.failure(
      failureKind: _RestoreFailureKind.restoreFileNotAccessible,
      errorMessage: 'Cannot inspect backup file size: $error',
    );
  }

  Database? sourceDb;
  final int sourceVersion;
  try {
    sourceDb = sqlite3.open(sourcePath, mode: OpenMode.readOnly)
      ..execute('PRAGMA busy_timeout = 5000;')
      ..execute('PRAGMA query_only = ON;');

    final qcRows = sourceDb.select('PRAGMA quick_check;');
    if (qcRows.length != 1 ||
        qcRows.first.values.isEmpty ||
        qcRows.first.values.first != 'ok') {
      _closeQuietly(sourceDb);
      return const _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage: 'Backup file failed PRAGMA quick_check.',
      );
    }

    final versionRows = sourceDb.select('PRAGMA user_version;');
    if (versionRows.length != 1 ||
        versionRows.first.values.isEmpty ||
        versionRows.first.values.first is! int) {
      _closeQuietly(sourceDb);
      return const _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage: 'Backup file has invalid PRAGMA user_version.',
      );
    }
    sourceVersion = versionRows.first.values.first! as int;
    if (sourceVersion <= 0) {
      _closeQuietly(sourceDb);
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage: 'Backup user_version must be > 0 (got $sourceVersion).',
      );
    }
    if (sourceVersion > targetSchemaVersion) {
      _closeQuietly(sourceDb);
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.unsupportedBackupSchemaVersion,
        errorMessage:
            'Backup schema v$sourceVersion > supported v$targetSchemaVersion.',
      );
    }

    final schemaError = _validateDesksSchema(sourceDb, sourceVersion);
    if (schemaError != null) {
      _closeQuietly(sourceDb);
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage: schemaError,
      );
    }

    final fkRows = sourceDb.select('PRAGMA foreign_key_check;');
    if (fkRows.isNotEmpty) {
      _closeQuietly(sourceDb);
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.invalidBackupFile,
        errorMessage:
            'Backup contains foreign key violations (${fkRows.length}).',
      );
    }
  } on SqliteException catch (error) {
    _closeQuietly(sourceDb);
    return _StageOutcome.failure(
      failureKind: _classifySourceSqliteError(error),
      errorMessage: 'SQLite inspection failed: $error',
    );
  } on Object catch (error) {
    _closeQuietly(sourceDb);
    return _StageOutcome.failure(
      failureKind: _RestoreFailureKind.restoreFileNotAccessible,
      errorMessage: 'Failed to inspect backup file: $error',
    );
  }

  // Ensure target parent directory exists before creating staged tmp file.
  final dbFile = File(dbPath);
  try {
    if (!dbFile.parent.existsSync()) {
      dbFile.parent.createSync(recursive: true);
    }
  } on FileSystemException catch (error) {
    _closeQuietly(sourceDb);
    return _StageOutcome.failure(
      failureKind: _RestoreFailureKind.restoreFailed,
      errorMessage: 'Cannot access database parent directory: $error',
    );
  }

  final runNonce = Random.secure().nextInt(0x7fffffff).toRadixString(16);
  final stagedPath = '$dbPath.restore.$pid.$runNonce.tmp';

  Database? destDb;
  try {
    File(stagedPath).createSync(exclusive: true);
    _applyPosixModeBestEffort(stagedPath, '600', warnings);
    destDb = sqlite3.open(stagedPath);
    final copy = backupAction ?? _defaultBackup;
    await copy(sourceDb, destDb);
    destDb.close();
    destDb = null;
    sourceDb.close();
    sourceDb = null;

    if (!_verifyStagedQuickCheckAndVersion(
      stagedPath,
      expectedVersion: sourceVersion,
    )) {
      _deleteFileAndSidecarsQuietly(stagedPath);
      return _StageOutcome.failure(
        failureKind: _RestoreFailureKind.restoreFailed,
        errorMessage: 'Staged copy failed post-backup verification.',
        warnings: warnings,
      );
    }

    return _StageOutcome.success(
      stagedPath: stagedPath,
      sourceSchemaVersion: sourceVersion,
      warnings: warnings,
    );
  } on Object catch (error) {
    _closeQuietly(destDb);
    _closeQuietly(sourceDb);
    _deleteFileAndSidecarsQuietly(stagedPath);
    return _StageOutcome.failure(
      failureKind: _RestoreFailureKind.restoreFailed,
      errorMessage: 'Failed to stage backup copy: $error',
      warnings: warnings,
    );
  }
}

Future<void> _defaultMigrateStagedDatabase(String stagedPath) async {
  final db = AppDatabase(NativeDatabase.createInBackground(File(stagedPath)));
  try {
    await db.customSelect('SELECT 1').get();
  } finally {
    await db.close();
  }
}

String? _verifyMigratedStaged({
  required String stagedPath,
  required int expectedSchemaVersion,
}) {
  Database? handle;
  try {
    handle = sqlite3.open(stagedPath, mode: OpenMode.readOnly)
      ..execute('PRAGMA query_only = ON;');
    final qc = handle.select('PRAGMA quick_check;');
    if (qc.length != 1 || qc.first.values.first != 'ok') {
      return 'Migrated staged database failed quick_check.';
    }
    final versionRows = handle.select('PRAGMA user_version;');
    if (versionRows.length != 1 ||
        versionRows.first.values.first != expectedSchemaVersion) {
      return 'Migrated staged database has unexpected user_version.';
    }
    final schemaError = _validateDesksSchema(handle, expectedSchemaVersion);
    if (schemaError != null) {
      return schemaError;
    }
    final fk = handle.select('PRAGMA foreign_key_check;');
    if (fk.isNotEmpty) {
      return 'Migrated staged database has foreign key violations.';
    }
    return null;
  } on Object catch (error) {
    return error.toString();
  } finally {
    _closeQuietly(handle);
  }
}

Future<_SafetyBackupOutcome> _createSafetyBackup({
  required String dbPath,
  required int nowUtcMillis,
  SqliteRestoreBackupAction? backupAction,
}) async {
  final currentFile = File(dbPath);
  final warnings = <String>[];
  if (!currentFile.existsSync()) {
    return _SafetyBackupOutcome.success(
      safetyBackupPath: null,
      warnings: warnings,
    );
  }

  final nowUtc = DateTime.fromMillisecondsSinceEpoch(nowUtcMillis, isUtc: true);
  final stamp = _formatUtcTimestamp(nowUtc);
  var candidate = '$dbPath.pre-restore-$stamp';
  var collisionIndex = 1;
  while (File(candidate).existsSync()) {
    candidate = '$dbPath.pre-restore-$stamp-$collisionIndex';
    collisionIndex++;
  }

  final runNonce = Random.secure().nextInt(0x7fffffff).toRadixString(16);
  final tmpSafetyPath = '$candidate.$pid.$runNonce.tmp';

  // Prefer read-only SQLite Online Backup API only when app.db is non-empty,
  // valid, and has no non-empty hot rollback journal (avoid readWrite opens
  // so a corrupted DB or hot journal is never mutated before preservation).
  final hotJournal = File('$dbPath-journal');
  var hasHotJournal = false;
  try {
    hasHotJournal = hotJournal.existsSync() && hotJournal.lengthSync() > 0;
  } on Object {
    hasHotJournal = true;
  }

  var copiedViaSqlite = false;
  if (currentFile.lengthSync() > 0 && !hasHotJournal) {
    Database? sourceDb;
    Database? destDb;
    try {
      sourceDb = sqlite3.open(dbPath, mode: OpenMode.readOnly)
        ..execute('PRAGMA busy_timeout = 5000;')
        ..execute('PRAGMA query_only = ON;');
      final qc = sourceDb.select('PRAGMA quick_check;');
      final qcOk = qc.length == 1 && qc.first.values.first == 'ok';
      if (qcOk) {
        File(tmpSafetyPath).createSync(exclusive: true);
        _applyPosixModeBestEffort(tmpSafetyPath, '600', warnings);
        destDb = sqlite3.open(tmpSafetyPath);
        final copy = backupAction ?? _defaultBackup;
        await copy(sourceDb, destDb);
        destDb.close();
        destDb = null;
        sourceDb.close();
        sourceDb = null;
        if (!_verifyQuickCheck(tmpSafetyPath)) {
          _deleteFileAndSidecarsQuietly(tmpSafetyPath);
          return _SafetyBackupOutcome.failure(
            errorMessage: 'Safety SQLite backup failed quick_check.',
            warnings: warnings,
          );
        }
        copiedViaSqlite = true;
      } else {
        _closeQuietly(sourceDb);
        sourceDb = null;
      }
    } on Object {
      _closeQuietly(destDb);
      _closeQuietly(sourceDb);
      _deleteFileAndSidecarsQuietly(tmpSafetyPath);
      copiedViaSqlite = false;
    }
  }

  final sidecarPairs = <(String tmpPath, String targetPath)>[];
  if (!copiedViaSqlite) {
    try {
      File(tmpSafetyPath).createSync(exclusive: true);
      _applyPosixModeBestEffort(tmpSafetyPath, '600', warnings);
      currentFile.copySync(tmpSafetyPath);
      _applyPosixModeBestEffort(tmpSafetyPath, '600', warnings);

      for (final suffix in _sqliteSidecarSuffixes) {
        final sourceSidecarPath = '$dbPath$suffix';
        if (FileSystemEntity.typeSync(sourceSidecarPath) ==
            FileSystemEntityType.file) {
          final tmpSidecarPath = '$candidate$suffix.$pid.$runNonce.tmp';
          final targetSidecarPath = '$candidate$suffix';
          File(tmpSidecarPath).createSync(exclusive: true);
          _applyPosixModeBestEffort(tmpSidecarPath, '600', warnings);
          File(sourceSidecarPath).copySync(tmpSidecarPath);
          _applyPosixModeBestEffort(tmpSidecarPath, '600', warnings);
          sidecarPairs.add((tmpSidecarPath, targetSidecarPath));
        }
      }
    } on Object catch (error) {
      _deleteFileAndSidecarsQuietly(tmpSafetyPath);
      for (final pair in sidecarPairs) {
        _deleteFileQuietly(pair.$1);
      }
      return _SafetyBackupOutcome.failure(
        errorMessage: 'Byte-copy safety backup failed: $error',
        warnings: warnings,
      );
    }
  }

  final renamedTargets = <String>[];
  try {
    File(tmpSafetyPath).renameSync(candidate);
    renamedTargets.add(candidate);
    for (final pair in sidecarPairs) {
      File(pair.$1).renameSync(pair.$2);
      renamedTargets.add(pair.$2);
    }
    return _SafetyBackupOutcome.success(
      safetyBackupPath: candidate,
      warnings: warnings,
    );
  } on Object catch (error) {
    _deleteFileAndSidecarsQuietly(tmpSafetyPath);
    for (final pair in sidecarPairs) {
      _deleteFileQuietly(pair.$1);
    }
    renamedTargets.forEach(_deleteFileQuietly);
    return _SafetyBackupOutcome.failure(
      errorMessage: 'Cannot finalize safety backup: $error',
      warnings: warnings,
    );
  }
}

void _swapStagedIntoDb({
  required String stagedPath,
  required String dbPath,
  required List<String> warnings,
}) {
  RandomAccessFile? lockHandle;
  try {
    final dbFile = File(dbPath);
    if (dbFile.existsSync()) {
      lockHandle = dbFile.openSync(mode: FileMode.append)..lockSync();
    }
    _deleteSidecarsAndMigrationMarkers(dbPath);
    File(stagedPath).renameSync(dbPath);
    _applyPosixModeBestEffort(dbPath, '600', warnings);
  } finally {
    try {
      lockHandle?.closeSync();
    } on Object {
      // Ignore unlock/close errors after the inode has been replaced.
    }
  }
}

void _rollbackFromSafetyBackup({
  required String? safetyPath,
  required String dbPath,
  required List<String> warnings,
}) {
  _deleteSidecarsAndMigrationMarkers(dbPath);
  if (safetyPath == null) {
    final dbFile = File(dbPath);
    if (dbFile.existsSync()) {
      dbFile.deleteSync();
    }
    return;
  }
  if (!File(safetyPath).existsSync()) {
    throw StateError('Safety backup missing at $safetyPath');
  }
  final nonce = Random.secure().nextInt(0x7fffffff).toRadixString(16);
  final rollbackTmp = '$dbPath.rollback.$pid.$nonce.tmp';
  final sidecarTemps = <(String tmpPath, String targetPath)>[];
  try {
    File(rollbackTmp).createSync(exclusive: true);
    _applyPosixModeBestEffort(rollbackTmp, '600', warnings);
    File(safetyPath).copySync(rollbackTmp);
    _applyPosixModeBestEffort(rollbackTmp, '600', warnings);

    for (final suffix in _sqliteSidecarSuffixes) {
      final safetySidecar = File('$safetyPath$suffix');
      if (safetySidecar.existsSync()) {
        final sidecarTmp = '$dbPath$suffix.rollback.$pid.$nonce.tmp';
        File(sidecarTmp).createSync(exclusive: true);
        _applyPosixModeBestEffort(sidecarTmp, '600', warnings);
        safetySidecar.copySync(sidecarTmp);
        _applyPosixModeBestEffort(sidecarTmp, '600', warnings);
        sidecarTemps.add((sidecarTmp, '$dbPath$suffix'));
      }
    }

    File(rollbackTmp).renameSync(dbPath);
    _applyPosixModeBestEffort(dbPath, '600', warnings);
    for (final pair in sidecarTemps) {
      File(pair.$1).renameSync(pair.$2);
      _applyPosixModeBestEffort(pair.$2, '600', warnings);
    }
  } catch (_) {
    _deleteFileAndSidecarsQuietly(rollbackTmp);
    for (final pair in sidecarTemps) {
      _deleteFileQuietly(pair.$1);
    }
    rethrow;
  }
}

String? _validateDesksSchema(Database db, int schemaVersion) {
  final requiredTables = <String, Set<String>>{
    'users': {'id', 'email', 'password_hash', 'created_at'},
    'boards': {
      'id',
      'owner_id',
      'title',
      'color_hex',
      if (schemaVersion >= 4) 'position',
      'created_at',
    },
    'board_lists': {
      'id',
      'board_id',
      'title',
      'position',
      if (schemaVersion >= 3) 'color_hex',
    },
    'cards': {
      'id',
      'list_id',
      'title',
      'description',
      'position',
      if (schemaVersion >= 3) 'color_hex',
      'created_at',
    },
    if (schemaVersion >= 2)
      'backup_settings': {
        'id',
        'is_enabled',
        'directory_path',
        'backup_on_startup',
        'retention_days',
      },
    if (schemaVersion >= 5) 'user_settings': {'user_id', 'show_today_board'},
    if (schemaVersion >= 6)
      'card_checklist_items': {
        'id',
        'card_id',
        'title',
        'is_completed',
        'position',
      },
  };

  final existingTables = db
      .select("SELECT name FROM sqlite_master WHERE type = 'table';")
      .map((row) => row['name'] as String)
      .toSet();

  for (final entry in requiredTables.entries) {
    if (!existingTables.contains(entry.key)) {
      return 'Missing required Desks table: ${entry.key}';
    }
    final columns = db
        .select('PRAGMA table_info(${entry.key});')
        .map((row) => row['name'] as String)
        .toSet();
    final missingColumns = entry.value.difference(columns);
    if (missingColumns.isNotEmpty) {
      return 'Missing required columns on ${entry.key}: $missingColumns';
    }
  }

  final unexpectedObjects = db.select(
    "SELECT type, name FROM sqlite_master WHERE type IN ('trigger', 'view');",
  );
  if (unexpectedObjects.isNotEmpty) {
    final first = unexpectedObjects.first;
    return 'Backup contains unsupported SQLite ${first['type']}: '
        '${first['name']}';
  }
  return null;
}

bool _verifyStagedQuickCheckAndVersion(
  String candidatePath, {
  required int expectedVersion,
}) {
  final file = File(candidatePath);
  if (!file.existsSync() || file.lengthSync() <= 0) {
    return false;
  }
  Database? handle;
  try {
    handle = sqlite3.open(candidatePath, mode: OpenMode.readOnly);
    final qc = handle.select('PRAGMA quick_check;');
    if (qc.length != 1 ||
        qc.first.values.isEmpty ||
        qc.first.values.first != 'ok') {
      return false;
    }
    final uv = handle.select('PRAGMA user_version;');
    return uv.length == 1 &&
        uv.first.values.isNotEmpty &&
        uv.first.values.first == expectedVersion;
  } on Object {
    return false;
  } finally {
    _closeQuietly(handle);
  }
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

Future<void> _defaultBackup(Database source, Database dest) {
  return source.backup(dest).drain<void>();
}

_RestoreFailureKind _classifySourceSqliteError(SqliteException error) {
  return switch (error.resultCode) {
    SqlError.SQLITE_CORRUPT ||
    SqlError.SQLITE_NOTADB => _RestoreFailureKind.invalidBackupFile,
    SqlError.SQLITE_CANTOPEN ||
    SqlError.SQLITE_PERM ||
    SqlError.SQLITE_IOERR ||
    SqlError.SQLITE_BUSY ||
    SqlError.SQLITE_LOCKED => _RestoreFailureKind.restoreFileNotAccessible,
    _ => _RestoreFailureKind.invalidBackupFile,
  };
}

bool _isPermissionOrMissingFsError(FileSystemException error) {
  final code = error.osError?.errorCode;
  return code == 1 || // EPERM
      code == 2 || // ENOENT
      code == 13 || // EACCES
      code == 20; // ENOTDIR
}

String _formatUtcTimestamp(DateTime utc) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = utc.year.toString().padLeft(4, '0');
  return '$year${two(utc.month)}${two(utc.day)}'
      'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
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
    // Do not mask primary error.
  }
}

void _deleteFileQuietly(String filePath) {
  try {
    final file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  } on Object {
    // Ignore cleanup errors.
  }
}

void _deleteSidecarsQuietly(String dbOrTmpPath) {
  for (final suffix in _sqliteSidecarSuffixes) {
    _deleteFileQuietly('$dbOrTmpPath$suffix');
  }
}

void _deleteFileAndSidecarsQuietly(String filePath) {
  _deleteSidecarsQuietly(filePath);
  try {
    final file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  } on Object {
    // Ignore cleanup errors.
  }
}

void _deleteSidecarsAndMigrationMarkers(String dbPath) {
  _deleteSidecarsQuietly(dbPath);
  final dbFile = File(dbPath);
  final dbName = path.basename(dbPath);
  final markerPrefix = '$dbName.migration-in-progress-';
  try {
    if (dbFile.parent.existsSync()) {
      for (final entity in dbFile.parent.listSync(followLinks: false)) {
        if (entity is File &&
            path.basename(entity.path).startsWith(markerPrefix)) {
          entity.deleteSync();
        }
      }
    }
  } on Object {
    // Ignore non-fatal marker cleanup errors.
  }
}
