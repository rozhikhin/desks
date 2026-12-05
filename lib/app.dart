import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/di/injection.dart';
import 'package:trello_clone/core/theme/app_theme.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';

/// Root widget mounted after the database opens.
class TrelloApp extends StatelessWidget {
  /// Uses the router and session bloc from [configureDependencies].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AuthService>.value(
      value: sl<AuthService>(),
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
