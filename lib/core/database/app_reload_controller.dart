import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';

/// Host widget contract driven by [AppReloadController] during a live
/// database swap so Drift watchers, BLoCs, and `GoRouter` dispose cleanly
/// before DI reset and remount cleanly after reopening `app.db`.
abstract interface class AppReloadHost {
  /// Unmounts the active app subtree and shows a neutral progress indicator
  /// while `app.db` is swapped.
  Future<void> beginDatabaseReload();

  /// Remounts the app tree with freshly wired DI and surfaces a confirmation
  /// banner for [restoredFileName] once auth session state resolves.
  void completeDatabaseReload({required String restoredFileName});

  /// Restores the mounted UI after an aborted or rolled-back swap.
  ///
  /// When [restoreFailed] is `true`, surfaces a failure banner after remounting
  /// because the previous `BackupSettingsCubit` was unmounted by reload.
  void abortDatabaseReload({bool restoreFailed = false});

  /// Switches the host to a fatal error screen when even rollback failed.
  void showFatalError({
    required String dbPath,
    String? logPath,
    DatabaseBootstrapFailure? failure,
    String? errorType,
    bool databaseUnmodified = true,
  });
}

/// Coordinates atomic database file replacement, dependency re-wiring, and
/// live UI reload without importing feature modules into core.
final class AppReloadController {
  /// Composition-root dependencies and test hooks are injected cleanly from DI.
  new({
    required this._registerDependencies,
    required this._resetDependencies,
    required this._onRestoredDependenciesReady,
    this._capturePreservedDependencies,
    DatabaseBootstrap? bootstrap,
    AppDatabase Function(String dbPath)? openDatabase,
    AppLogger? logger,
  }) : _bootstrap = bootstrap ?? DatabaseBootstrap(),
       _openDatabase = openDatabase ?? _defaultOpenDatabase,
       _logger = logger ?? const AppLogger.noop();

  final void Function(AppDatabase database, String dbPath)
  _registerDependencies;
  final Future<void> Function() _resetDependencies;
  final void Function() _onRestoredDependenciesReady;
  final void Function()? _capturePreservedDependencies;
  final DatabaseBootstrap _bootstrap;
  final AppDatabase Function(String dbPath) _openDatabase;
  final AppLogger _logger;

  /// Logger bound to this reload controller (used when showing fatal UI).
  AppLogger get logger => _logger;

  AppReloadHost? _host;

  /// Registers the currently mounted app reload host state.
  // ignore: use_setters_to_change_properties
  void attachHost(AppReloadHost host) {
    _host = host;
  }

  /// Unregisters [host] on dispose without clearing a newer host.
  void detachHost(AppReloadHost host) {
    if (identical(_host, host)) {
      _host = null;
    }
  }

  /// Executes Phase B of restore inside an already running app session:
  /// captures host-level dependencies, unmounts UI, resets DI (closing
  /// `AppDatabase`), swaps `app.db`, re-opens & re-wires DI without triggering
  /// startup backup, and remounts.
  ///
  /// On any swap/open failure, rolls back from [rollbackOnDisk] and restores
  /// the prior session cleanly (or calls [AppReloadHost.showFatalError] if
  /// rollback itself cannot reopen the database).
  Future<bool> swapAndReload({
    required String dbPath,
    required String restoredFileName,
    required void Function() swapOnDisk,
    required void Function() rollbackOnDisk,
  }) async {
    final host = _host;
    _capturePreservedDependencies?.call();

    if (host != null) {
      await host.beginDatabaseReload();
    }

    await _resetQuietly();

    var swapped = false;
    AppDatabase? newDatabase;
    var wiredNew = false;
    try {
      swapOnDisk();
      swapped = true;

      final prepared = await _bootstrap.prepare(dbPath);
      final preparedResult = prepared.fold<DatabaseBootstrapResult?>((failure) {
        _logger.error('Restored database failed bootstrap: $failure');
        return null;
      }, (result) => result);
      if (preparedResult == null) {
        throw StateError('Restored database bootstrap returned Left');
      }

      newDatabase = _openDatabase(dbPath);
      await newDatabase.customSelect('SELECT 1').get();

      _registerDependencies(newDatabase, dbPath);
      wiredNew = true;
      _onRestoredDependenciesReady();

      host?.completeDatabaseReload(restoredFileName: restoredFileName);
      return true;
    } on Object catch (error, stackTrace) {
      _logger.error('Live database restore failed', error, stackTrace);
      if (wiredNew) {
        await _resetQuietly();
      }
      if (newDatabase != null) {
        await _closeQuietly(newDatabase);
      }

      if (!swapped) {
        final reopened = await _reopenPriorDatabase(
          dbPath: dbPath,
          host: host,
          restoreFailed: true,
        );
        if (!reopened) {
          host?.showFatalError(
            dbPath: dbPath,
            logPath: _logger.logFilePath,
            errorType: error.runtimeType.toString(),
          );
        }
        return false;
      }

      try {
        rollbackOnDisk();
      } on Object catch (rollbackError, rollbackStack) {
        _logger.error(
          'Database rollback after failed restore failed',
          rollbackError,
          rollbackStack,
        );
        host?.showFatalError(
          dbPath: dbPath,
          logPath: _logger.logFilePath,
          errorType: rollbackError.runtimeType.toString(),
          databaseUnmodified: false,
        );
        return false;
      }

      final rolledBackOk = await _reopenPriorDatabase(
        dbPath: dbPath,
        host: host,
        restoreFailed: true,
      );
      if (!rolledBackOk) {
        host?.showFatalError(
          dbPath: dbPath,
          logPath: _logger.logFilePath,
          errorType: error.runtimeType.toString(),
          databaseUnmodified: false,
        );
      }
      return false;
    }
  }

  /// Executes Phase B when recovering from `DatabaseFatalErrorApp` (no prior
  /// open `AppDatabase` exists).
  Future<bool> recoverFromFatalScreen({
    required String dbPath,
    required void Function() swapOnDisk,
    required void Function() rollbackOnDisk,
  }) async {
    var swapped = false;
    AppDatabase? newDatabase;
    var wired = false;
    try {
      swapOnDisk();
      swapped = true;

      final prepared = await _bootstrap.prepare(dbPath);
      final preparedResult = prepared.fold<DatabaseBootstrapResult?>((failure) {
        _logger.error('Fatal-screen restore failed bootstrap: $failure');
        return null;
      }, (result) => result);
      if (preparedResult == null) {
        throw StateError('Restored database bootstrap returned Left');
      }

      newDatabase = _openDatabase(dbPath);
      await newDatabase.customSelect('SELECT 1').get();

      await _resetQuietly();
      _registerDependencies(newDatabase, dbPath);
      wired = true;
      _onRestoredDependenciesReady();
      return true;
    } on Object catch (error, stackTrace) {
      _logger.error('Fatal-screen restore failed', error, stackTrace);
      if (wired) {
        await _resetQuietly();
      }
      if (newDatabase != null) {
        await _closeQuietly(newDatabase);
      }
      if (swapped) {
        try {
          rollbackOnDisk();
        } on Object catch (rollbackError, rollbackStack) {
          _logger.error(
            'Fatal-screen rollback failed',
            rollbackError,
            rollbackStack,
          );
        }
      }
      return false;
    }
  }

  Future<bool> _reopenPriorDatabase({
    required String dbPath,
    required AppReloadHost? host,
    required bool restoreFailed,
  }) async {
    AppDatabase? priorDb;
    var wired = false;
    try {
      final prepared = await _bootstrap.prepare(dbPath);
      if (prepared.isLeft()) {
        return false;
      }
      priorDb = _openDatabase(dbPath);
      await priorDb.customSelect('SELECT 1').get();
      _registerDependencies(priorDb, dbPath);
      wired = true;
      _onRestoredDependenciesReady();
      host?.abortDatabaseReload(restoreFailed: restoreFailed);
      return true;
    } on Object catch (error, stackTrace) {
      _logger.error('Failed to reopen prior database', error, stackTrace);
      if (wired) {
        await _resetQuietly();
      }
      if (priorDb != null) {
        await _closeQuietly(priorDb);
      }
      return false;
    }
  }

  Future<void> _resetQuietly() async {
    try {
      await _resetDependencies();
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Failed to reset dependencies on reload',
        error,
        stackTrace,
      );
    }
  }

  Future<void> _closeQuietly(AppDatabase database) async {
    try {
      await database.close();
    } on Object catch (error, stackTrace) {
      _logger.warning('Failed to close database on reload', error, stackTrace);
    }
  }
}

AppDatabase _defaultOpenDatabase(String dbPath) {
  return AppDatabase(NativeDatabase(File(dbPath)));
}

/// Awaits one frame so Flutter finishes unmounting the old widget tree before
/// DI reset closes `AppDatabase`.
Future<void> waitForReloadFrameUnmount() async {
  final binding = WidgetsBinding.instance..scheduleFrame();
  await binding.endOfFrame;
}
