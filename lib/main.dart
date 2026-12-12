import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_restorer.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = AppLogger.forPlatform();
  FlutterError.onError = (details) {
    logger.error('Uncaught FlutterError', details.exception, details.stack);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.error('Uncaught platform error', error, stackTrace);
    return false;
  };
  runApp(await buildRootApp(logger: logger));
}

/// Prepares storage, opens the database, wires DI, and builds the root widget.
///
/// Any failure (including [Error] / [StateError] during directory lookup,
/// bootstrap, database open, or `onUpgrade`) closes an opened handle and
/// returns [DatabaseFatalErrorApp] instead of throwing or mounting `GoRouter`.
Future<Widget> buildRootApp({
  Future<Directory> Function()? getSupportDirectory,
  DatabaseBootstrap? bootstrap,
  AppDatabase Function(String dbPath)? openDatabase,
  void Function(AppDatabase database)? registerDependencies,
  Future<void> Function()? resetDependencies,
  void Function()? onDependenciesReady,
  Widget Function()? buildApp,
  ISessionStorage? fatalSessionStorage,
  IBackupFilePicker? fatalFilePicker,
  AppLogger? logger,
}) async {
  final activeLogger = logger ?? const AppLogger.noop();
  final resolveDir = getSupportDirectory ?? getApplicationSupportDirectory;
  final bootstrapper = bootstrap ?? DatabaseBootstrap();
  final openDb = openDatabase ?? _defaultOpenDatabase;
  final wireDependencies = registerDependencies;
  final resetDeps = resetDependencies ?? sl.reset;
  final onReady =
      onDependenciesReady ??
      (() {
        sl<AuthBloc>().add(const AuthEvent.started());
        unawaited(sl<BackupService>().runStartupBackupIfEnabled());
      });
  final appBuilder = buildApp ?? (() => const DesksApp());

  final reloadController = AppReloadController(
    bootstrap: bootstrapper,
    openDatabase: openDb,
    resetDependencies: resetDeps,
    logger: activeLogger,
  );

  AppDatabase? database;
  String? dbPath;
  var databaseOpened = false;
  var dependenciesWired = false;
  try {
    final supportDirectory = await resolveDir();
    dbPath = path.join(supportDirectory.path, 'app.db');
    // Integrity check and pre-migration backup finish before any router exists.
    final prepared = await bootstrapper.prepare(dbPath);
    final preparedResult = prepared.fold((failure) {
      activeLogger.error('Database bootstrap failed: $failure');
      return null;
    }, (result) => result);
    if (preparedResult == null) {
      return _buildFatalScreen(
        failure: prepared.getLeft().toNullable(),
        dbPath: dbPath,
        logPath: activeLogger.logFilePath,
        logger: activeLogger,
        reloadController: reloadController,
        sessionStorage: fatalSessionStorage,
        filePicker: fatalFilePicker,
      );
    }

    database = openDb(dbPath);
    await database.customSelect('SELECT 1').get();
    databaseOpened = true;

    if (preparedResult.backupPath != null &&
        preparedResult.previousVersion > 0) {
      try {
        await bootstrapper.markMigrationSucceeded(
          dbPath: dbPath,
          fromVersion: preparedResult.previousVersion,
        );
      } on Object catch (archiveError, archiveStack) {
        activeLogger.warning(
          'Failed to archive pre-migration backup after successful migration',
          archiveError,
          archiveStack,
        );
      }
    }

    dependenciesWired = true;
    if (wireDependencies != null) {
      wireDependencies(database);
    } else {
      configureDependencies(
        database: database,
        dbPath: dbPath,
        reloadController: reloadController,
        logger: activeLogger,
      );
    }
    onReady();
    return appBuilder();
  } on Object catch (error, stackTrace) {
    activeLogger.error('Application startup failed', error, stackTrace);
    if (dependenciesWired) {
      await _resetQuietly(resetDeps, activeLogger);
    }
    if (database != null) {
      await _closeQuietly(database, activeLogger);
    }
    return _buildFatalScreen(
      dbPath: dbPath,
      logPath: activeLogger.logFilePath,
      errorType: error.runtimeType.toString(),
      databaseUnmodified: !databaseOpened,
      logger: activeLogger,
      reloadController: reloadController,
      sessionStorage: fatalSessionStorage,
      filePicker: fatalFilePicker,
    );
  }
}

DatabaseFatalErrorApp _buildFatalScreen({
  required String? dbPath,
  required String? logPath,
  required AppLogger logger,
  required AppReloadController reloadController,
  DatabaseBootstrapFailure? failure,
  String? errorType,
  bool databaseUnmodified = true,
  ISessionStorage? sessionStorage,
  IBackupFilePicker? filePicker,
}) {
  if (dbPath == null) {
    return DatabaseFatalErrorApp(
      failure: failure,
      logPath: logPath,
      errorType: errorType,
      databaseUnmodified: databaseUnmodified,
    );
  }

  final platform = MethodChannelDesktopPlatform(logger: logger);
  final resolvedPicker = filePicker ?? platform;
  final restorer = SqliteBackupRestorer(
    dbPath: dbPath,
    logger: logger,
    swapAndReload:
        ({
          required dbPath,
          required restoredFileName,
          required swapOnDisk,
          required rollbackOnDisk,
        }) {
          return reloadController.recoverFromFatalScreen(
            dbPath: dbPath,
            swapOnDisk: swapOnDisk,
            rollbackOnDisk: rollbackOnDisk,
            sessionStorage: sessionStorage,
            urlLauncher: platform,
            directoryPicker: platform,
            filePicker: resolvedPicker,
          );
        },
  );

  return DatabaseFatalErrorApp(
    failure: failure,
    dbPath: dbPath,
    logPath: logPath,
    errorType: errorType,
    databaseUnmodified: databaseUnmodified,
    filePicker: resolvedPicker,
    reloadController: reloadController,
    onRestoreFromBackup: (backupPath) =>
        restorer.restoreBackup(backupFilePath: backupPath),
  );
}

AppDatabase _defaultOpenDatabase(String dbPath) {
  return AppDatabase(NativeDatabase(File(dbPath)));
}

Future<void> _resetQuietly(
  Future<void> Function() resetDependencies,
  AppLogger logger,
) async {
  try {
    await resetDependencies();
  } on Object catch (error, stackTrace) {
    logger.warning('Failed to reset dependencies on error', error, stackTrace);
  }
}

Future<void> _closeQuietly(AppDatabase database, AppLogger logger) async {
  try {
    await database.close();
  } on Object catch (error, stackTrace) {
    logger.warning('Failed to close database on error', error, stackTrace);
  }
}
