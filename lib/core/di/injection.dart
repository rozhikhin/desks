import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/router/app_router.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/domain/i_auth_repository.dart';
import 'package:trello_clone/features/auth/infrastructure/password_hasher.dart';
import 'package:trello_clone/features/auth/infrastructure/session_storage.dart';
import 'package:trello_clone/features/auth/infrastructure/sqlite_auth_repository.dart';
import 'package:trello_clone/features/auth/infrastructure/users_dao.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/i_kanban_repository.dart';
import 'package:trello_clone/features/kanban/infrastructure/kanban_dao.dart';
import 'package:trello_clone/features/kanban/infrastructure/sqlite_kanban_repository.dart';

/// Service locator filled by [configureDependencies].
final GetIt sl = GetIt.instance;

/// Registers the open [database], auth, kanban services, and the router.
///
/// Call this only after bootstrap returned success and [database] opened.
/// A fatal database screen does not call this.
///
/// [sessionStorage] defaults to [SecureSessionStorage] (GNOME Keyring).
/// Tests pass an in-memory implementation so they never touch the keyring.
/// The session bloc stays unknown until the caller adds `AuthEvent.started`.
void configureDependencies({
  required AppDatabase database,
  ISessionStorage? sessionStorage,
}) {
  sl
    ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
    ..registerSingleton<UsersDao>(database.usersDao)
    ..registerSingleton<PasswordHasher>(const PasswordHasher())
    ..registerSingleton<ISessionStorage>(
      sessionStorage ?? const SecureSessionStorage(),
    )
    ..registerSingleton<IAuthRepository>(
      SqliteAuthRepository(
        usersDao: sl<UsersDao>(),
        passwordHasher: sl<PasswordHasher>(),
        sessionStorage: sl<ISessionStorage>(),
      ),
    )
    ..registerSingleton<AuthService>(AuthService(sl<IAuthRepository>()))
    ..registerSingleton<KanbanDao>(database.kanbanDao)
    ..registerSingleton<IKanbanRepository>(
      SqliteKanbanRepository(kanbanDao: sl<KanbanDao>()),
    )
    ..registerSingleton<BoardsService>(BoardsService(sl<IKanbanRepository>()))
    ..registerSingleton<BoardDetailService>(
      BoardDetailService(sl<IKanbanRepository>()),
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
