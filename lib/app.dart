import 'dart:async';

import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/presentation/cubit/backup_settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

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
  var _generation = 0;
  var _isReloading = false;
  String? _pendingRestoredFileName;

  DatabaseBootstrapFailure? _fatalFailure;
  String? _fatalDbPath;
  String? _fatalErrorType;
  var _fatalDatabaseUnmodified = false;
  var _isFatal = false;

  @override
  void initState() {
    super.initState();
    _pendingRestoredFileName = widget.initialRestoredFileName;
    _syncAttachedController();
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
    });
  }

  @override
  void abortDatabaseReload() {
    if (!mounted) {
      return;
    }
    _detachController();
    _syncAttachedController();
    setState(() {
      _isReloading = false;
      _generation++;
    });
  }

  @override
  void showFatalError({
    required String dbPath,
    DatabaseBootstrapFailure? failure,
    String? errorType,
    bool databaseUnmodified = true,
  }) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isReloading = false;
      _isFatal = true;
      _fatalDbPath = dbPath;
      _fatalFailure = failure;
      _fatalErrorType = errorType;
      _fatalDatabaseUnmodified = databaseUnmodified;
    });
  }

  void _maybeShowRestoredBanner(AuthState authState) {
    final fileName = _pendingRestoredFileName;
    if (fileName == null || authState is AuthUnknown) {
      return;
    }
    _pendingRestoredFileName = null;
    final requiresLogin = authState is AuthUnauthenticated;
    final message = BackupSettingsCubit.formatRestoreSuccessMessage(
      fileName,
      requiresLogin: requiresLogin,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _scaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isFatal) {
      return DatabaseFatalErrorApp(
        failure: _fatalFailure,
        dbPath: _fatalDbPath,
        errorType: _fatalErrorType,
        databaseUnmodified: _fatalDatabaseUnmodified,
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
    _maybeShowRestoredBanner(authBloc.state);

    return KeyedSubtree(
      key: ValueKey<int>(_generation),
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthService>.value(value: sl<AuthService>()),
          RepositoryProvider<BoardsService>.value(value: sl<BoardsService>()),
          RepositoryProvider<BoardDetailService>.value(
            value: sl<BoardDetailService>(),
          ),
          RepositoryProvider<BackupService>.value(value: sl<BackupService>()),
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
                _pendingRestoredFileName != null && current is! AuthUnknown,
            listener: (_, authState) => _maybeShowRestoredBanner(authState),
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
