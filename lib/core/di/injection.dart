import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/router/app_router.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';

/// Service locator filled by [configureDependencies].
final GetIt sl = GetIt.instance;

/// Registers the open [database], the session bloc, and the router.
///
/// Call this only after bootstrap returned success and [database] opened.
/// A fatal database screen does not call this.
void configureDependencies({required AppDatabase database}) {
  sl
    ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
    ..registerSingleton<AuthBloc>(AuthBloc(), dispose: (bloc) => bloc.close())
    ..registerSingleton<GoRouter>(
      createAppRouter(sl<AuthBloc>()),
      dispose: (router) => router.dispose(),
    );
}
