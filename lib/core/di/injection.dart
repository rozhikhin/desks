import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/core/router/app_router.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/infrastructure/password_hasher.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/infrastructure/sqlite_auth_repository.dart';
import 'package:desks/features/auth/infrastructure/users_dao.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/infrastructure/kanban_dao.dart';
import 'package:desks/features/kanban/infrastructure/sqlite_kanban_repository.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/i_backup_executor.dart';
import 'package:desks/features/settings/domain/i_backup_restorer.dart';
import 'package:desks/features/settings/domain/i_backup_settings_repository.dart';
import 'package:desks/features/settings/domain/i_user_preferences_repository.dart';
import 'package:desks/features/settings/infrastructure/settings_dao.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_executor.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_restorer.dart';
import 'package:desks/features/settings/infrastructure/sqlite_backup_settings_repository.dart';
import 'package:desks/features/settings/infrastructure/sqlite_user_preferences_repository.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

/// Service locator filled by [configureDependencies].
final GetIt sl = GetIt.instance;

/// Builds an [AppReloadController] wired to [configureDependencies] and
/// `GetIt`, preserving session/platform adapters across live database swaps and
/// fatal startup recovery.
AppReloadController createAppReloadController({
  DatabaseBootstrap? bootstrap,
  AppDatabase Function(String dbPath)? openDatabase,
  Future<void> Function()? resetDependencies,
  ISessionStorage? sessionStorage,
  IExternalUrlLauncher? urlLauncher,
  IDirectoryPicker? directoryPicker,
  IBackupFilePicker? backupFilePicker,
  AppLogger? logger,
}) {
  final activeLogger = logger ?? const AppLogger.noop();
  var preservedSessionStorage = sessionStorage;
  var preservedUrlLauncher = urlLauncher;
  var preservedDirectoryPicker = directoryPicker;
  var preservedBackupFilePicker = backupFilePicker;

  AppReloadController? controllerRef;
  final controller = AppReloadController(
    bootstrap: bootstrap,
    openDatabase: openDatabase,
    logger: activeLogger,
    resetDependencies: resetDependencies ?? sl.reset,
    capturePreservedDependencies: () {
      if (sl.isRegistered<ISessionStorage>()) {
        preservedSessionStorage = sl<ISessionStorage>();
      }
      if (sl.isRegistered<IExternalUrlLauncher>()) {
        preservedUrlLauncher = sl<IExternalUrlLauncher>();
      }
      if (sl.isRegistered<IDirectoryPicker>()) {
        preservedDirectoryPicker = sl<IDirectoryPicker>();
      }
      if (sl.isRegistered<IBackupFilePicker>()) {
        preservedBackupFilePicker = sl<IBackupFilePicker>();
      }
    },
    registerDependencies: (database, dbPath) {
      configureDependencies(
        database: database,
        dbPath: dbPath,
        sessionStorage: preservedSessionStorage,
        urlLauncher: preservedUrlLauncher,
        directoryPicker: preservedDirectoryPicker,
        backupFilePicker: preservedBackupFilePicker,
        reloadController: controllerRef,
        logger: activeLogger,
      );
    },
    onRestoredDependenciesReady: () {
      // Intentionally do NOT invoke BackupService.runStartupBackupIfEnabled()
      // after restore so old backups are not pruned immediately.
      sl<AuthBloc>().add(const AuthEvent.started());
    },
  );
  controllerRef = controller;
  return controller;
}

/// Registers the open [database], auth, kanban, settings services, and router.
///
/// Call this only after bootstrap returned success and [database] opened.
/// A fatal database screen does not call this.
///
/// [sessionStorage] defaults to [SecureSessionStorage] (GNOME Keyring).
/// Tests pass an in-memory implementation so they never touch the keyring.
/// The session bloc stays unknown until the caller adds `AuthEvent.started`.
void configureDependencies({
  required AppDatabase database,
  String? dbPath,
  ISessionStorage? sessionStorage,
  IBackupExecutor? backupExecutor,
  IBackupRestorer? backupRestorer,
  IExternalUrlLauncher? urlLauncher,
  IDirectoryPicker? directoryPicker,
  IBackupFilePicker? backupFilePicker,
  AppReloadController? reloadController,
  AppLogger? logger,
}) {
  final activeLogger = logger ?? const AppLogger.noop();
  final defaultPlatform = MethodChannelDesktopPlatform(logger: activeLogger);
  final resolvedUrlLauncher = urlLauncher ?? defaultPlatform;
  final resolvedDirectoryPicker = directoryPicker ?? defaultPlatform;
  final resolvedBackupFilePicker = backupFilePicker ?? defaultPlatform;
  final resolvedSessionStorage = sessionStorage ?? const SecureSessionStorage();
  final resolvedReloadController =
      reloadController ??
      (dbPath != null
          ? createAppReloadController(
              sessionStorage: resolvedSessionStorage,
              urlLauncher: resolvedUrlLauncher,
              directoryPicker: resolvedDirectoryPicker,
              backupFilePicker: resolvedBackupFilePicker,
              logger: activeLogger,
            )
          : null);
  final resolvedBackupExecutor =
      backupExecutor ??
      (dbPath != null
          ? SqliteBackupExecutor(dbPath: dbPath, logger: activeLogger)
          : const UnconfiguredBackupExecutor());
  final resolvedBackupRestorer =
      backupRestorer ??
      (dbPath != null
          ? SqliteBackupRestorer(
              dbPath: dbPath,
              logger: activeLogger,
              swapAndReload: resolvedReloadController?.swapAndReload,
            )
          : const UnconfiguredBackupRestorer());

  sl
    ..registerSingleton<AppLogger>(activeLogger)
    ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
    ..registerSingleton<IExternalUrlLauncher>(resolvedUrlLauncher)
    ..registerSingleton<IDirectoryPicker>(resolvedDirectoryPicker)
    ..registerSingleton<IBackupFilePicker>(resolvedBackupFilePicker);

  // Do NOT attach a dispose callback to AppReloadController so it survives
  // sl.reset() during live database restore and can be re-registered cleanly.
  if (resolvedReloadController != null) {
    sl.registerSingleton<AppReloadController>(resolvedReloadController);
  }

  sl
    ..registerSingleton<UsersDao>(database.usersDao)
    ..registerSingleton<PasswordHasher>(const PasswordHasher())
    ..registerSingleton<ISessionStorage>(resolvedSessionStorage)
    ..registerSingleton<IAuthRepository>(
      SqliteAuthRepository(
        usersDao: sl<UsersDao>(),
        passwordHasher: sl<PasswordHasher>(),
        sessionStorage: sl<ISessionStorage>(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerSingleton<AuthService>(
      AuthService(sl<IAuthRepository>()),
      dispose: (service) => service.dispose(),
    )
    ..registerSingleton<KanbanDao>(database.kanbanDao)
    ..registerSingleton<IKanbanRepository>(
      SqliteKanbanRepository(
        kanbanDao: sl<KanbanDao>(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerSingleton<BoardsService>(BoardsService(sl<IKanbanRepository>()))
    ..registerSingleton<BoardDetailService>(
      BoardDetailService(sl<IKanbanRepository>()),
    )
    ..registerSingleton<TodayBoardService>(
      TodayBoardService(sl<IKanbanRepository>()),
    )
    ..registerSingleton<SettingsDao>(database.settingsDao)
    ..registerSingleton<IUserPreferencesRepository>(
      SqliteUserPreferencesRepository(
        settingsDao: sl<SettingsDao>(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerSingleton<UserPreferencesService>(
      UserPreferencesService(sl<IUserPreferencesRepository>()),
    )
    ..registerSingleton<IBackupSettingsRepository>(
      SqliteBackupSettingsRepository(
        settingsDao: sl<SettingsDao>(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerSingleton<IBackupExecutor>(resolvedBackupExecutor)
    ..registerSingleton<IBackupRestorer>(resolvedBackupRestorer)
    ..registerSingleton<BackupService>(
      BackupService(
        settingsRepository: sl<IBackupSettingsRepository>(),
        executor: sl<IBackupExecutor>(),
        restorer: sl<IBackupRestorer>(),
        logger: sl<AppLogger>(),
      ),
      dispose: (service) => service.dispose(),
    )
    ..registerSingleton<AuthBloc>(
      AuthBloc(sl<AuthService>()),
      dispose: (bloc) => bloc.close(),
    )
    ..registerSingleton<GoRouter>(
      createAppRouter(sl<AuthBloc>()),
      dispose: (router) => router.dispose(),
    );
}
