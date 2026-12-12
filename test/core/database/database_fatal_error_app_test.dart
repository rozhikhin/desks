import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('openspec/project.md — Надёжность данных: '
      'экран «Не удалось открыть данные. Файл базы не изменён.» '
      'на русской локали без GoRouter', (tester) async {
    await tester.pumpWidget(const DatabaseFatalErrorApp());

    const message = 'Не удалось открыть данные. Файл базы не изменён.';
    expect(find.text(message), findsOneWidget);

    final context = tester.element(find.text(message));
    expect(Localizations.localeOf(context), const Locale('ru'));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Отмена');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Доски');
    expect(app.locale, const Locale('ru'));
    expect(app.routerConfig, isNull);
    expect(
      app.localizationsDelegates,
      contains(GlobalMaterialLocalizations.delegate),
    );
    expect(find.byType(InheritedGoRouter), findsNothing);
  });

  testWidgets('отображает детали и пути для каждого варианта '
      'DatabaseBootstrapFailure', (tester) async {
    const dbPath = '/home/user/.local/share/ru.itwk.desks/app.db';
    const logPath = '/home/user/.local/state/ru.itwk.desks/desks.log';

    final cases = <(DatabaseBootstrapFailure, String)>[
      (
        const DatabaseBootstrapFailure.openFailed(
          dbPath: dbPath,
          message: 'locked',
        ),
        'файл или каталог базы недоступен',
      ),
      (
        const DatabaseBootstrapFailure.corruptedDatabase(
          dbPath: dbPath,
          message: 'Database file is empty.',
        ),
        'файл базы пуст (0 байт)',
      ),
      (
        const DatabaseBootstrapFailure.corruptedDatabase(
          dbPath: dbPath,
          message: 'malformed',
        ),
        'файл базы повреждён',
      ),
      (
        const DatabaseBootstrapFailure.backupFailed(
          dbPath: dbPath,
          backupPath: '$dbPath.pre-migration-v1',
          message: 'disk full',
        ),
        'не удалось создать резервную копию',
      ),
      (
        const DatabaseBootstrapFailure.migrationFailed(
          dbPath: dbPath,
          fromVersion: 1,
          toVersion: 2,
          message: 'boom',
        ),
        'сбой обновления схемы базы (v1 → v2)',
      ),
      (
        const DatabaseBootstrapFailure.unsupportedSchemaVersion(
          dbPath: dbPath,
          userVersion: 3,
          targetSchemaVersion: 1,
        ),
        'более новой версией приложения (v3, текущая v1)',
      ),
    ];

    for (final (failure, expectedSnippet) in cases) {
      await tester.pumpWidget(
        DatabaseFatalErrorApp(
          failure: failure,
          dbPath: dbPath,
          logPath: logPath,
        ),
      );
      expect(
        find.text('Не удалось открыть данные. Файл базы не изменён.'),
        findsOneWidget,
      );
      expect(find.textContaining(expectedSnippet), findsOneWidget);
      expect(find.text('Файл базы: $dbPath'), findsOneWidget);
      expect(find.text('Журнал ошибок: $logPath'), findsOneWidget);
    }
  });

  testWidgets('не выводит «Файл базы не изменён», если сбой произошёл после '
      'открытия базы', (tester) async {
    await tester.pumpWidget(
      const DatabaseFatalErrorApp(
        dbPath: '/tmp/app.db',
        logPath: '/tmp/desks.log',
        errorType: 'StateError',
        databaseUnmodified: false,
      ),
    );

    expect(find.text('Не удалось запустить приложение.'), findsOneWidget);
    expect(find.textContaining('Файл базы не изменён'), findsNothing);
    expect(find.text('Тип ошибки: StateError'), findsOneWidget);
    expect(find.text('Файл базы: /tmp/app.db'), findsOneWidget);
    expect(find.text('Журнал ошибок: /tmp/desks.log'), findsOneWidget);
  });
}
