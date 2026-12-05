import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:trello_clone/core/theme/app_theme.dart';

/// Standalone window shown when `app.db` cannot be opened.
///
/// Does not mount a router or the session bloc. The database file is left
/// as it was.
class DatabaseFatalErrorApp extends StatelessWidget {
  /// Russian fatal screen from `openspec/project.md`.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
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
          child: Text(
            'Не удалось открыть данные. Файл базы не изменён.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
