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

/// Service locator filled by [configureDependencies].
final GetIt sl = GetIt.instance;

/// Registers the open [database], the auth stack, and the router.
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
    ..registerSingleton<AuthBloc>(
      AuthBloc(sl<AuthService>()),
      dispose: (bloc) => bloc.close(),
    )
    ..registerSingleton<GoRouter>(
      createAppRouter(sl<AuthBloc>()),
      dispose: (router) => router.dispose(),
    );
}
