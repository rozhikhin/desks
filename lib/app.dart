import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/di/injection.dart';
import 'package:trello_clone/core/theme/app_theme.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';

/// Root widget mounted after the database opens.
class TrelloApp extends StatelessWidget {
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
