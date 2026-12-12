import 'package:desks/core/di/injection.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

/// Root widget mounted after the database opens.
class DesksApp extends StatelessWidget {
  /// Uses the router and session bloc from [configureDependencies].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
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
      ],
      child: BlocProvider<AuthBloc>.value(
        value: sl<AuthBloc>(),
        child: MaterialApp.router(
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
    );
  }
}
