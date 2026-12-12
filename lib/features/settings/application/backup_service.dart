import 'dart:async';

import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/i_backup_executor.dart';
import 'package:desks/features/settings/domain/i_backup_restorer.dart';
import 'package:desks/features/settings/domain/i_backup_settings_repository.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_restorer.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_service.freezed.dart';

/// How a backup run was initiated.
enum BackupTrigger {
  /// Explicitly triggered by the user from Settings.
  manual,

  /// Triggered automatically after application startup.
  startup,
}

/// Reactive status of the latest backup execution in the current app session.
@freezed
sealed class BackupRunStatus with _$BackupRunStatus {
  /// No backup has been executed in this session yet.
  const factory idle() = BackupRunIdle;

  /// A backup is currently executing.
  const factory running({required BackupTrigger trigger}) = BackupRunRunning;

  /// The last backup completed successfully.
  const factory succeeded({
    required BackupTrigger trigger,
    required BackupResult result,
  }) = BackupRunSucceeded;

  /// The last backup failed with [failure].
  const factory failed({
    required BackupTrigger trigger,
    required BackupFailure failure,
  }) = BackupRunFailed;
}

enum _ActiveOperation { none, backup, restore }

/// Coordinates backup settings persistence, manual/startup backup execution,
/// and safe atomic database restore.
///
/// Not `final`: presentation tests implement it with mocktail.
class BackupService {
  /// Creates the application service around persistence, backup, and restore
  /// ports.
  new({
    required this._settingsRepository,
    required this._executor,
    IBackupRestorer? restorer,
    this._logger = const AppLogger.noop(),
  }) : _restorer = restorer ?? const UnconfiguredBackupRestorer();

  final IBackupSettingsRepository _settingsRepository;
  final IBackupExecutor _executor;
  final IBackupRestorer _restorer;
  final AppLogger _logger;
  final StreamController<BackupRunStatus> _statusController =
      StreamController<BackupRunStatus>.broadcast();

  BackupRunStatus _currentStatus = const BackupRunStatus.idle();
  _ActiveOperation _activeOperation = _ActiveOperation.none;
  var _disposed = false;

  /// Broadcast stream of backup execution status changes.
  Stream<BackupRunStatus> get statusStream => _statusController.stream;

  /// Latest backup execution status for this session.
  BackupRunStatus get currentStatus => _currentStatus;

  /// Whether a backup operation is currently in progress.
  bool get isRunning => _activeOperation == _ActiveOperation.backup;

  /// Whether a restore operation is currently in progress.
  bool get isRestoring => _activeOperation == _ActiveOperation.restore;

  /// Loads stored settings or [BackupSettings.defaults].
  Future<Either<BackupFailure, BackupSettings>> loadSettings() {
    return _settingsRepository.load();
  }

  /// Validates (when [isEnabled] is `true`) and saves backup settings.
  ///
  /// When [isEnabled] is `false`, previously stored values in other fields are
  /// preserved so toggling backup off never wipes user configuration.
  Future<Either<BackupFailure, BackupSettings>> saveSettings({
    required bool isEnabled,
    required String directoryPath,
    required bool backupOnStartup,
    required String retentionDaysInput,
  }) async {
    if (isEnabled) {
      final pathResult = _validateDirectoryPath(directoryPath);
      final BackupDirectoryPath validPath;
      switch (pathResult) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          validPath = value;
      }

      final days = RetentionDays.fromInput(retentionDaysInput);
      if (!days.isValid()) {
        return const Left(BackupFailure.invalidRetentionDays());
      }

      final settings = BackupSettings(
        isEnabled: true,
        directoryPath: validPath.getOrCrash(),
        backupOnStartup: backupOnStartup,
        retentionDays: days.getOrCrash(),
      );
      final saved = await _settingsRepository.save(settings);
      return saved.map((_) => settings);
    }

    final parsedDays = RetentionDays.fromInput(retentionDaysInput);
    int resolvedDays;
    if (parsedDays.isValid()) {
      resolvedDays = parsedDays.getOrCrash();
    } else {
      final existing = await _settingsRepository.load();
      resolvedDays = existing.fold(
        (_) => RetentionDays.defaultDays,
        (stored) => stored.retentionDays,
      );
    }

    final settings = BackupSettings(
      directoryPath: directoryPath.trim(),
      backupOnStartup: backupOnStartup,
      retentionDays: resolvedDays,
    );
    final saved = await _settingsRepository.save(settings);
    return saved.map((_) => settings);
  }

  /// Runs a manual backup using persisted settings.
  ///
  /// Refuses to run when `isEnabled == false` or another backup/restore runs.
  Future<Either<BackupFailure, BackupResult>> runManualBackup() async {
    final busyFailure = _busyFailure();
    if (busyFailure != null) {
      return Left(busyFailure);
    }
    _activeOperation = _ActiveOperation.backup;
    _emitStatus(const BackupRunStatus.running(trigger: BackupTrigger.manual));
    try {
      final loaded = await _settingsRepository.load();
      final BackupSettings settings;
      switch (loaded) {
        case Left(:final value):
          _emitStatus(
            BackupRunStatus.failed(
              trigger: BackupTrigger.manual,
              failure: value,
            ),
          );
          return Left(value);
        case Right(:final value):
          settings = value;
      }

      if (!settings.isEnabled) {
        const failure = BackupFailure.backupDisabled();
        _emitStatus(
          const BackupRunStatus.failed(
            trigger: BackupTrigger.manual,
            failure: failure,
          ),
        );
        return const Left(failure);
      }

      return await _executeValidated(
        settings: settings,
        trigger: BackupTrigger.manual,
      );
    } on Object catch (error, stackTrace) {
      _logger.error('Unexpected manual backup failure', error, stackTrace);
      const failure = BackupFailure.backupFailed();
      _emitStatus(
        const BackupRunStatus.failed(
          trigger: BackupTrigger.manual,
          failure: failure,
        ),
      );
      return const Left(failure);
    } finally {
      _activeOperation = _ActiveOperation.none;
    }
  }

  /// Runs an automatic backup on startup only when
  /// `isEnabled && backupOnStartup`.
  ///
  /// Never throws; startup failures are logged and surfaced via [statusStream].
  Future<Either<BackupFailure, Option<BackupResult>>>
  runStartupBackupIfEnabled() async {
    final busyFailure = _busyFailure();
    if (busyFailure != null) {
      return Left(busyFailure);
    }
    _activeOperation = _ActiveOperation.backup;
    try {
      final loaded = await _settingsRepository.load();
      final BackupSettings settings;
      switch (loaded) {
        case Left(:final value):
          _logger.warning('Startup backup skipped: failed to load settings');
          _emitStatus(
            BackupRunStatus.failed(
              trigger: BackupTrigger.startup,
              failure: value,
            ),
          );
          return Left(value);
        case Right(:final value):
          settings = value;
      }

      if (!settings.isEnabled || !settings.backupOnStartup) {
        return const Right(None());
      }

      _emitStatus(
        const BackupRunStatus.running(trigger: BackupTrigger.startup),
      );
      final outcome = await _executeValidated(
        settings: settings,
        trigger: BackupTrigger.startup,
      );
      return outcome.map(some);
    } on Object catch (error, stackTrace) {
      _logger.error('Unexpected startup backup failure', error, stackTrace);
      const failure = BackupFailure.backupFailed();
      _emitStatus(
        const BackupRunStatus.failed(
          trigger: BackupTrigger.startup,
          failure: failure,
        ),
      );
      return const Left(failure);
    } finally {
      _activeOperation = _ActiveOperation.none;
    }
  }

  /// Validates [raw] as a restore backup file path before opening confirmation.
  Either<BackupFailure, BackupFilePath> validateRestoreFilePath(String raw) {
    final candidate = BackupFilePath(raw);
    return candidate.value.fold(
      (failure) => switch (failure) {
        EmptyValue() => const Left(BackupFailure.emptyRestoreFilePath()),
        _ => const Left(BackupFailure.invalidRestoreFilePath()),
      },
      (_) => Right(candidate),
    );
  }

  /// Validates [backupFilePath] and atomically restores the database via
  /// [IBackupRestorer].
  Future<Either<BackupFailure, RestoreResult>> restoreFromBackup(
    String backupFilePath,
  ) async {
    final busyFailure = _busyFailure();
    if (busyFailure != null) {
      return Left(busyFailure);
    }

    final validPathEither = validateRestoreFilePath(backupFilePath);
    final BackupFilePath validPath;
    switch (validPathEither) {
      case Left(:final value):
        return Left(value);
      case Right(:final value):
        validPath = value;
    }

    _activeOperation = _ActiveOperation.restore;
    try {
      return await _restorer.restoreBackup(backupFilePath: validPath);
    } on Object catch (error, stackTrace) {
      _logger.error('Unexpected restore failure', error, stackTrace);
      return const Left(BackupFailure.restoreFailed());
    } finally {
      _activeOperation = _ActiveOperation.none;
    }
  }

  BackupFailure? _busyFailure() {
    return switch (_activeOperation) {
      _ActiveOperation.none => null,
      _ActiveOperation.backup => const BackupFailure.backupAlreadyInProgress(),
      _ActiveOperation.restore =>
        const BackupFailure.restoreAlreadyInProgress(),
    };
  }

  /// Closes [statusStream] and ignores subsequent late emissions.
  Future<void> dispose() async {
    _disposed = true;
    if (!_statusController.isClosed) {
      await _statusController.close();
    }
  }

  Future<Either<BackupFailure, BackupResult>> _executeValidated({
    required BackupSettings settings,
    required BackupTrigger trigger,
  }) async {
    final pathResult = _validateDirectoryPath(settings.directoryPath);
    final BackupDirectoryPath validPath;
    switch (pathResult) {
      case Left(:final value):
        _emitStatus(BackupRunStatus.failed(trigger: trigger, failure: value));
        return Left(value);
      case Right(:final value):
        validPath = value;
    }

    final validDays = RetentionDays(settings.retentionDays);
    if (!validDays.isValid()) {
      const failure = BackupFailure.invalidRetentionDays();
      _emitStatus(BackupRunStatus.failed(trigger: trigger, failure: failure));
      return const Left(failure);
    }

    final result = await _executor.executeBackup(
      directoryPath: validPath,
      retentionDays: validDays,
    );
    switch (result) {
      case Left(:final value):
        _emitStatus(BackupRunStatus.failed(trigger: trigger, failure: value));
      case Right(:final value):
        _emitStatus(BackupRunStatus.succeeded(trigger: trigger, result: value));
    }
    return result;
  }

  Either<BackupFailure, BackupDirectoryPath> _validateDirectoryPath(
    String raw,
  ) {
    final candidate = BackupDirectoryPath(raw);
    return candidate.value.fold(
      (failure) => switch (failure) {
        EmptyValue() => const Left(BackupFailure.emptyDirectoryPath()),
        _ => const Left(BackupFailure.invalidDirectoryPath()),
      },
      (_) => Right(candidate),
    );
  }

  void _emitStatus(BackupRunStatus status) {
    _currentStatus = status;
    if (!_disposed && !_statusController.isClosed) {
      _statusController.add(status);
    }
  }
}
