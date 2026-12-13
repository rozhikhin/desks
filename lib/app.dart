import 'dart:async';

import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_restorer.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:desks/features/settings/presentation/cubit/backup_settings_cubit.dart';
import 'package:desks/features/settings/presentation/widgets/fatal_restore_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

/// Constructs [DatabaseFatalErrorApp] at the app/composition boundary so
/// `DatabaseFatalErrorApp` stays free of feature imports.
///
/// Recovery from backup is disabled when `dbPath == null` or when [failure] is
/// [DatabaseOpenFailed] (for example an OS lock held by another process).
DatabaseFatalErrorApp buildFatalErrorApp({
  required String? dbPath,
  required String? logPath,
  required AppLogger logger,
  required AppReloadController reloadController,
  DatabaseBootstrapFailure? failure,
  String? errorType,
  bool databaseUnmodified = true,
  IBackupFilePicker? filePicker,
  FatalRecoveredAppBuilder? buildRecoveredApp,
}) {
  if (dbPath == null || failure is DatabaseOpenFailed) {
    return DatabaseFatalErrorApp(
      failure: failure,
      dbPath: dbPath,
      logPath: logPath,
      errorType: errorType,
      databaseUnmodified: databaseUnmodified,
    );
  }

  final resolvedPicker =
      filePicker ?? MethodChannelDesktopPlatform(logger: logger);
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
          );
        },
  );

  return DatabaseFatalErrorApp(
    failure: failure,
    dbPath: dbPath,
    logPath: logPath,
    errorType: errorType,
    databaseUnmodified: databaseUnmodified,
    restoreSectionBuilder: (_, onRecovered) => FatalRestoreCard(
      dbPath: dbPath,
      filePicker: resolvedPicker,
      onRestoreFromBackup: (backupPath) =>
          restorer.restoreBackup(backupFilePath: backupPath),
      onRecovered: onRecovered,
    ),
    buildRecoveredApp:
        buildRecoveredApp ??
        (restoredFileName) => DesksApp(
          reloadController: reloadController,
          initialRestoredFileName: restoredFileName,
        ),
  );
}

/// Root widget mounted after the database opens.
class DesksApp extends StatefulWidget {
  /// Uses the router and session bloc from [configureDependencies].
  const new({this.reloadController, this.initialRestoredFileName, super.key});

  /// Optional controller attached during live database restore.
  final AppReloadController? reloadController;

  /// When non-null (e.g. after recovering from `DatabaseFatalErrorApp`),
  /// surfaces a confirmation SnackBar once `AuthBloc` resolves session state.
  final String? initialRestoredFileName;

  @override
  State<DesksApp> createState() => _DesksAppState();
}

class _DesksAppState extends State<DesksApp> implements AppReloadHost {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  AppReloadController? _attachedController;
  IBackupFilePicker? _preservedFilePicker;
  AppLogger? _preservedLogger;
  var _generation = 0;
  var _isReloading = false;
  String? _pendingRestoredFileName;
  var _pendingRestoreFailed = false;
  var _noticeCheckScheduled = false;

  DatabaseBootstrapFailure? _fatalFailure;
  String? _fatalDbPath;
  String? _fatalLogPath;
  String? _fatalErrorType;
  var _fatalDatabaseUnmodified = false;
  var _isFatal = false;

  @override
  void initState() {
    super.initState();
    _pendingRestoredFileName = widget.initialRestoredFileName;
    _syncAttachedController();
    if (_pendingRestoredFileName != null) {
      _schedulePendingNoticeCheck();
    }
  }

  @override
  void didUpdateWidget(covariant DesksApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.reloadController, widget.reloadController)) {
      _detachController();
      _syncAttachedController();
    }
  }

  @override
  void dispose() {
    _detachController();
    super.dispose();
  }

  void _syncAttachedController() {
    final resolved =
        widget.reloadController ??
        (sl.isRegistered<AppReloadController>()
            ? sl<AppReloadController>()
            : null);
    if (resolved != null) {
      resolved.attachHost(this);
      _attachedController = resolved;
    }
  }

  void _detachController() {
    _attachedController?.detachHost(this);
    _attachedController = null;
  }

  @override
  Future<void> beginDatabaseReload() async {
    if (!mounted) {
      return;
    }
    if (sl.isRegistered<IBackupFilePicker>()) {
      _preservedFilePicker = sl<IBackupFilePicker>();
    }
    if (sl.isRegistered<AppLogger>()) {
      _preservedLogger = sl<AppLogger>();
    }
    setState(() {
      _isReloading = true;
    });
    await waitForReloadFrameUnmount();
  }

  @override
  void completeDatabaseReload({required String restoredFileName}) {
    if (!mounted) {
      return;
    }
    _detachController();
    _syncAttachedController();
    setState(() {
      _isReloading = false;
      _generation++;
      _pendingRestoredFileName = restoredFileName;
      _pendingRestoreFailed = false;
    });
    _schedulePendingNoticeCheck();
  }

  @override
  void abortDatabaseReload({bool restoreFailed = false}) {
    if (!mounted) {
      return;
    }
    _detachController();
    _syncAttachedController();
    setState(() {
      _isReloading = false;
      _generation++;
      if (restoreFailed) {
        _pendingRestoreFailed = true;
      }
    });
    if (restoreFailed) {
      _schedulePendingNoticeCheck();
    }
  }

  @override
  void showFatalError({
    required String dbPath,
    String? logPath,
    DatabaseBootstrapFailure? failure,
    String? errorType,
    bool databaseUnmodified = true,
  }) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isReloading = false;
      _pendingRestoredFileName = null;
      _pendingRestoreFailed = false;
      _isFatal = true;
      _fatalDbPath = dbPath;
      _fatalLogPath = logPath ?? _preservedLogger?.logFilePath;
      _fatalFailure = failure;
      _fatalErrorType = errorType;
      _fatalDatabaseUnmodified = databaseUnmodified;
    });
  }

  void _schedulePendingNoticeCheck() {
    if (_noticeCheckScheduled) {
      return;
    }
    _noticeCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _noticeCheckScheduled = false;
      if (!mounted ||
          _isReloading ||
          _isFatal ||
          !sl.isRegistered<AuthBloc>()) {
        return;
      }
      _maybeShowPendingNotice(sl<AuthBloc>().state);
    });
  }

  void _maybeShowPendingNotice(AuthState authState) {
    if (authState is AuthUnknown) {
      return;
    }
    final fileName = _pendingRestoredFileName;
    final failed = _pendingRestoreFailed;
    if (fileName == null && !failed) {
      return;
    }

    _pendingRestoredFileName = null;
    _pendingRestoreFailed = false;

    final String message;
    if (fileName != null) {
      final requiresLogin = authState is AuthUnauthenticated;
      message = BackupSettingsCubit.formatRestoreSuccessMessage(
        fileName,
        requiresLogin: requiresLogin,
      );
    } else {
      message = mapBackupFailureToMessage(const BackupFailure.restoreFailed());
    }

    _scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isFatal) {
      final effectiveLogger =
          _preservedLogger ??
          _attachedController?.logger ??
          const AppLogger.noop();
      final effectiveController =
          _attachedController ??
          widget.reloadController ??
          createAppReloadController(
            backupFilePicker: _preservedFilePicker,
            logger: effectiveLogger,
          );
      return buildFatalErrorApp(
        failure: _fatalFailure,
        dbPath: _fatalDbPath,
        logPath: _fatalLogPath ?? effectiveLogger.logFilePath,
        errorType: _fatalErrorType,
        databaseUnmodified: _fatalDatabaseUnmodified,
        logger: effectiveLogger,
        reloadController: effectiveController,
        filePicker: _preservedFilePicker,
        buildRecoveredApp: (restoredFileName) => DesksApp(
          key: ValueKey<int>(_generation + 1),
          reloadController: effectiveController,
          initialRestoredFileName: restoredFileName,
        ),
      );
    }

    if (_isReloading) {
      return MaterialApp(
        title: 'Доски',
        theme: AppTheme.light(),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Восстановление базы данных...'),
              ],
            ),
          ),
        ),
      );
    }

    final authBloc = sl<AuthBloc>();

    return KeyedSubtree(
      key: ValueKey<int>(_generation),
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: sl<AuthService>()),
          RepositoryProvider<BoardsService>.value(value: sl<BoardsService>()),
          RepositoryProvider<BoardDetailService>.value(
            value: sl<BoardDetailService>(),
          ),
          RepositoryProvider<TodayBoardService>.value(
            value: sl<TodayBoardService>(),
          ),
          RepositoryProvider<BackupService>.value(value: sl<BackupService>()),
          RepositoryProvider<UserPreferencesService>.value(
            value: sl<UserPreferencesService>(),
          ),
          RepositoryProvider<IExternalUrlLauncher>.value(
            value: sl<IExternalUrlLauncher>(),
          ),
          RepositoryProvider<IDirectoryPicker>.value(
            value: sl<IDirectoryPicker>(),
          ),
          RepositoryProvider<IBackupFilePicker>.value(
            value: sl<IBackupFilePicker>(),
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: BlocListener<AuthBloc, AuthState>(
            listenWhen: (_, current) =>
                (_pendingRestoredFileName != null || _pendingRestoreFailed) &&
                current is! AuthUnknown,
            listener: (_, authState) => _maybeShowPendingNotice(authState),
            child: MaterialApp.router(
              scaffoldMessengerKey: _scaffoldMessengerKey,
              title: 'Доски',
              theme: AppTheme.light(),
              locale: const Locale('ru'),
              supportedLocales: const [Locale('ru')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              routerConfig: sl<GoRouter>(),
            ),
          ),
        ),
      ),
    );
  }
}
