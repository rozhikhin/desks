import 'dart:async';

import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:path/path.dart' as path;

part 'backup_settings_cubit.freezed.dart';

/// UI state for the Backup & Restore sections on `/settings`.
@freezed
sealed class BackupSettingsState with _$BackupSettingsState {
  /// Defaults to loading state before settings are read from SQLite.
  const factory({
    @Default(true) bool isLoading,
    @Default(false) bool isEnabled,
    @Default('') String directoryPath,
    @Default(false) bool backupOnStartup,
    @Default('30') String retentionDaysText,
    @Default(BackupSettings.defaults) BackupSettings savedSettings,
    @Default(false) bool isSaving,
    @Default(false) bool isBackingUp,
    @Default('') String restoreFilePath,
    @Default(false) bool isRestoring,
    String? directoryError,
    String? retentionDaysError,
    BackupFailure? loadFailure,
    BackupFailure? actionFailure,
    String? infoMessage,
    String? warningMessage,
    String? restoreFileError,
    BackupFailure? restoreFailure,
    String? restoreInfoMessage,
    String? restoreWarningMessage,
    @Default(BackupRunStatus.idle()) BackupRunStatus lastRunStatus,
    @Default(0) int externalTextRevision,
  }) = _BackupSettingsState;

  const new _();

  /// Whether the current form values differ from the last persisted settings.
  bool get hasUnsavedChanges =>
      isEnabled != savedSettings.isEnabled ||
      directoryPath.trim() != savedSettings.directoryPath ||
      backupOnStartup != savedSettings.backupOnStartup ||
      retentionDaysText.trim() != savedSettings.retentionDays.toString();

  /// Whether any async operation (saving, backing up, or restoring) is active.
  bool get isBusy => isSaving || isBackingUp || isRestoring;
}

/// Manages form state, persistence, directory/file picking, manual backup
/// runs, and database restore.
final class BackupSettingsCubit extends Cubit<BackupSettingsState> {
  /// Subscribes to `backupService.statusStream` immediately so an in-flight or
  /// completed startup backup is reflected in the UI.
  new({
    required BackupService backupService,
    required this._directoryPicker,
    required this._filePicker,
  }) : _backupService = backupService,
       super(
         BackupSettingsState(
           isBackingUp: backupService.isRunning,
           isRestoring: backupService.isRestoring,
           lastRunStatus: backupService.currentStatus,
         ),
       ) {
    _statusSub = _backupService.statusStream.listen(_onRunStatus);
  }

  final BackupService _backupService;
  final IDirectoryPicker _directoryPicker;
  final IBackupFilePicker _filePicker;
  late final StreamSubscription<BackupRunStatus> _statusSub;

  /// Loads persisted settings from [BackupService].
  Future<void> load() async {
    emit(
      state.copyWith(
        isLoading: true,
        loadFailure: null,
        directoryError: null,
        retentionDaysError: null,
      ),
    );
    final result = await _backupService.loadSettings();
    if (isClosed) {
      return;
    }
    result.match(
      (failure) {
        emit(state.copyWith(isLoading: false, loadFailure: failure));
      },
      (settings) {
        emit(
          state.copyWith(
            isLoading: false,
            loadFailure: null,
            savedSettings: settings,
            isEnabled: settings.isEnabled,
            directoryPath: settings.directoryPath,
            backupOnStartup: settings.backupOnStartup,
            retentionDaysText: settings.retentionDays.toString(),
            externalTextRevision: state.externalTextRevision + 1,
          ),
        );
      },
    );
  }

  /// Toggles the master backup checkbox.
  void enabledChanged(bool value) {
    if (state.isLoading || state.isBusy) {
      return;
    }
    emit(
      state.copyWith(
        isEnabled: value,
        directoryError: null,
        retentionDaysError: null,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );
  }

  /// Updates the backup directory text from manual user input.
  void directoryPathChanged(String value) {
    if (!state.isEnabled || state.isBusy) {
      return;
    }
    emit(
      state.copyWith(
        directoryPath: value,
        directoryError: null,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );
  }

  /// Opens the native desktop directory picker and updates `directoryPath`.
  Future<void> pickDirectory() async {
    if (!state.isEnabled || state.isLoading || state.isBusy) {
      return;
    }
    final picked = await _directoryPicker.pickDirectory(
      initialDirectory: state.directoryPath,
    );
    if (isClosed) {
      return;
    }
    picked.match(
      (failure) {
        emit(
          state.copyWith(
            warningMessage: mapDirectoryPickerFailureToMessage(failure),
            infoMessage: null,
          ),
        );
      },
      (selectedPath) {
        if (selectedPath == null || selectedPath.isEmpty) {
          return;
        }
        emit(
          state.copyWith(
            directoryPath: selectedPath,
            directoryError: null,
            actionFailure: null,
            infoMessage: null,
            warningMessage: null,
            externalTextRevision: state.externalTextRevision + 1,
          ),
        );
      },
    );
  }

  /// Toggles automatic backup after application startup.
  void backupOnStartupChanged(bool value) {
    if (!state.isEnabled || state.isBusy) {
      return;
    }
    emit(
      state.copyWith(
        backupOnStartup: value,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );
  }

  /// Updates the retention period text input.
  void retentionDaysChanged(String value) {
    if (!state.isEnabled || state.isBusy) {
      return;
    }
    emit(
      state.copyWith(
        retentionDaysText: value,
        retentionDaysError: null,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );
  }

  /// Updates the restore file path from manual user input.
  ///
  /// Available regardless of whether automatic/manual backup is enabled.
  void restoreFilePathChanged(String value) {
    if (state.isLoading || state.isBusy) {
      return;
    }
    emit(
      state.copyWith(
        restoreFilePath: value,
        restoreFileError: null,
        restoreFailure: null,
        restoreInfoMessage: null,
        restoreWarningMessage: null,
      ),
    );
  }

  /// Opens the native desktop file picker and updates `restoreFilePath`.
  Future<void> pickRestoreFile() async {
    if (state.isLoading || state.isBusy) {
      return;
    }
    final trimmedFile = state.restoreFilePath.trim();
    final trimmedDir = state.directoryPath.trim();
    final initialDir = trimmedFile.isNotEmpty
        ? path.dirname(trimmedFile)
        : (trimmedDir.isNotEmpty ? trimmedDir : null);

    final picked = await _filePicker.pickBackupFile(
      initialDirectory: initialDir,
    );
    if (isClosed) {
      return;
    }
    picked.match(
      (failure) {
        emit(
          state.copyWith(
            restoreWarningMessage: mapFilePickerFailureToMessage(failure),
            restoreInfoMessage: null,
          ),
        );
      },
      (selectedPath) {
        if (selectedPath == null || selectedPath.isEmpty) {
          return;
        }
        emit(
          state.copyWith(
            restoreFilePath: selectedPath,
            restoreFileError: null,
            restoreFailure: null,
            restoreInfoMessage: null,
            restoreWarningMessage: null,
            externalTextRevision: state.externalTextRevision + 1,
          ),
        );
      },
    );
  }

  /// Validates the restore file path before presenting the confirmation dialog.
  ///
  /// Returns the validated path string when valid, or `null` after emitting the
  /// corresponding field error.
  String? validateRestorePathForConfirmation() {
    if (state.isLoading || state.isBusy) {
      return null;
    }
    final validated = _backupService.validateRestoreFilePath(
      state.restoreFilePath,
    );
    return validated.match(
      (failure) {
        emit(
          state.copyWith(
            restoreFileError: mapBackupFailureToMessage(failure),
            restoreFailure: null,
            restoreInfoMessage: null,
            restoreWarningMessage: null,
          ),
        );
        return null;
      },
      (validPath) {
        final normalized = validPath.getOrCrash();
        emit(
          state.copyWith(
            restoreFilePath: normalized,
            restoreFileError: null,
            restoreFailure: null,
            restoreInfoMessage: null,
            restoreWarningMessage: null,
            externalTextRevision: state.externalTextRevision + 1,
          ),
        );
        return normalized;
      },
    );
  }

  /// Executes restore for the confirmed path via [BackupService].
  Future<Either<BackupFailure, RestoreResult>> confirmRestore() async {
    if (state.isLoading || state.isBusy) {
      return const Left(BackupFailure.restoreAlreadyInProgress());
    }
    final validEither = _backupService.validateRestoreFilePath(
      state.restoreFilePath,
    );
    final BackupFilePath validPath;
    switch (validEither) {
      case Left(:final value):
        emit(
          state.copyWith(
            restoreFileError: mapBackupFailureToMessage(value),
            restoreFailure: null,
          ),
        );
        return Left(value);
      case Right(:final value):
        validPath = value;
    }

    emit(
      state.copyWith(
        isRestoring: true,
        restoreFileError: null,
        restoreFailure: null,
        restoreInfoMessage: null,
        restoreWarningMessage: null,
      ),
    );

    final result = await _backupService.restoreFromBackup(
      validPath.getOrCrash(),
    );
    if (isClosed) {
      return result;
    }

    result.match(_emitRestoreFailure, (restoreResult) {
      emit(
        state.copyWith(
          isRestoring: false,
          restoreFailure: null,
          restoreFileError: null,
          restoreInfoMessage: formatRestoreSuccessMessage(
            path.basename(restoreResult.sourceFilePath),
            requiresLogin: false,
          ),
        ),
      );
    });
    return result;
  }

  /// Validates and saves the current form settings.
  Future<bool> save() async {
    if (state.isLoading || state.isBusy) {
      return false;
    }
    emit(
      state.copyWith(
        isSaving: true,
        directoryError: null,
        retentionDaysError: null,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );

    final result = await _backupService.saveSettings(
      isEnabled: state.isEnabled,
      directoryPath: state.directoryPath,
      backupOnStartup: state.backupOnStartup,
      retentionDaysInput: state.retentionDaysText,
    );
    if (isClosed) {
      return false;
    }

    var savedOk = false;
    result.match(
      (failure) {
        _emitValidationOrActionFailure(failure, isSaving: false);
      },
      (saved) {
        savedOk = true;
        emit(
          state.copyWith(
            isSaving: false,
            savedSettings: saved,
            isEnabled: saved.isEnabled,
            directoryPath: saved.directoryPath,
            backupOnStartup: saved.backupOnStartup,
            retentionDaysText: saved.retentionDays.toString(),
            infoMessage: 'Настройки сохранены',
            actionFailure: null,
            directoryError: null,
            retentionDaysError: null,
            externalTextRevision: state.externalTextRevision + 1,
          ),
        );
      },
    );
    return savedOk;
  }

  /// Runs a manual backup using strictly the persisted settings.
  ///
  /// Refuses to run when backups are disabled or when the form has unsaved
  /// changes (users must save settings explicitly first).
  Future<bool> runManualBackup() async {
    if (!state.isEnabled ||
        state.hasUnsavedChanges ||
        state.isLoading ||
        state.isBusy) {
      return false;
    }
    emit(
      state.copyWith(
        isBackingUp: true,
        directoryError: null,
        retentionDaysError: null,
        actionFailure: null,
        infoMessage: null,
        warningMessage: null,
      ),
    );

    final runResult = await _backupService.runManualBackup();
    if (isClosed) {
      return false;
    }

    var succeeded = false;
    runResult.match(
      (failure) {
        _emitValidationOrActionFailure(failure, isBackingUp: false);
      },
      (backup) {
        succeeded = true;
        emit(
          state.copyWith(
            isBackingUp: false,
            actionFailure: null,
            infoMessage: formatBackupSuccessMessage(backup),
            warningMessage: backup.failedDeleteCount > 0
                ? 'Не удалось удалить часть устаревших копий '
                      '(${backup.failedDeleteCount}).'
                : null,
          ),
        );
      },
    );
    return succeeded;
  }

  void _onRunStatus(BackupRunStatus status) {
    if (isClosed) {
      return;
    }
    switch (status) {
      case BackupRunIdle():
        emit(state.copyWith(isBackingUp: false, lastRunStatus: status));
      case BackupRunRunning():
        emit(state.copyWith(isBackingUp: true, lastRunStatus: status));
      case BackupRunSucceeded():
        emit(state.copyWith(isBackingUp: false, lastRunStatus: status));
      case BackupRunFailed():
        emit(state.copyWith(isBackingUp: false, lastRunStatus: status));
    }
  }

  void _emitValidationOrActionFailure(
    BackupFailure failure, {
    bool? isSaving,
    bool? isBackingUp,
  }) {
    final nextSaving = isSaving ?? state.isSaving;
    final nextBackingUp = isBackingUp ?? state.isBackingUp;
    switch (failure) {
      case EmptyDirectoryPath() || InvalidDirectoryPath():
        emit(
          state.copyWith(
            isSaving: nextSaving,
            isBackingUp: nextBackingUp,
            directoryError: mapBackupFailureToMessage(failure),
            actionFailure: null,
          ),
        );
      case InvalidRetentionDays():
        emit(
          state.copyWith(
            isSaving: nextSaving,
            isBackingUp: nextBackingUp,
            retentionDaysError: mapBackupFailureToMessage(failure),
            actionFailure: null,
          ),
        );
      default:
        emit(
          state.copyWith(
            isSaving: nextSaving,
            isBackingUp: nextBackingUp,
            actionFailure: failure,
          ),
        );
    }
  }

  void _emitRestoreFailure(BackupFailure failure) {
    switch (failure) {
      case EmptyRestoreFilePath() || InvalidRestoreFilePath():
        emit(
          state.copyWith(
            isRestoring: false,
            restoreFileError: mapBackupFailureToMessage(failure),
            restoreFailure: null,
          ),
        );
      default:
        emit(state.copyWith(isRestoring: false, restoreFailure: failure));
    }
  }

  /// Formats a human-readable Russian summary for a completed [BackupResult].
  static String formatBackupSuccessMessage(BackupResult result) {
    final fileName = path.basename(result.backupFilePath);
    if (result.deletedExpiredCount > 0) {
      return 'Резервная копия создана: $fileName. '
          'Удалено устаревших копий: ${result.deletedExpiredCount}.';
    }
    return 'Резервная копия создана: $fileName';
  }

  /// Formats the post-restore notification message from `openspec/specs/settings/spec.md`.
  static String formatRestoreSuccessMessage(
    String fileName, {
    required bool requiresLogin,
  }) {
    if (requiresLogin) {
      return 'База данных восстановлена из резервной копии: $fileName. '
          'Войдите в учётную запись.';
    }
    return 'База данных восстановлена из резервной копии: $fileName';
  }

  /// Default retention text string (`'30'`).
  static String get defaultRetentionDaysText =>
      RetentionDays.defaultDays.toString();

  @override
  Future<void> close() async {
    await _statusSub.cancel();
    await super.close();
  }
}
