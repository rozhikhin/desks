import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/presentation/pages/login_page.dart';
import 'package:desks/main.dart' as app_main;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as path;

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

  testWidgets(
    'Scenario: Восстановление с фатального экрана запуска при повреждённой '
    'app.db — recovers via backup and transitions to DesksApp',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('fatal_restore_');
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(sl.reset);
        await tester.pump(const Duration(milliseconds: 50));
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbPath = path.join(tempDir.path, 'app.db');
      final backupPath = path.join(tempDir.path, 'valid_backup.db');
      final logFile = File(path.join(tempDir.path, 'desks.log'));
      await tester.runAsync(() async {
        final validDb = AppDatabase(NativeDatabase(File(backupPath)));
        await validDb.customSelect('SELECT 1').get();
        await validDb.close();
      });

      // Corrupt app.db on disk so buildRootApp returns DatabaseFatalErrorApp.
      File(dbPath).writeAsBytesSync(<int>[10, 20, 30, 40]);

      final widget = await tester.runAsync(
        () => app_main.buildRootApp(
          getSupportDirectory: () async => tempDir,
          bootstrap: DatabaseBootstrap(),
          fatalSessionStorage: _NullSessionStorage(),
          fatalFilePicker: _StaticFilePicker(backupPath),
          logger: AppLogger(logFile: logFile),
        ),
      );
      expect(widget, isA<DatabaseFatalErrorApp>());

      await tester.pumpWidget(widget!);
      await tester.pumpAndSettle();

      expect(
        find.text('Не удалось открыть данные. Файл базы не изменён.'),
        findsOneWidget,
      );
      expect(find.text('Восстановление из резервной копии'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('fatal_restore_pick_file_button')),
      );
      await tester.tap(find.byKey(const Key('fatal_restore_pick_file_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('fatal_restore_button')));
      await tester.tap(find.byKey(const Key('fatal_restore_button')));
      await tester.pumpAndSettle();

      expect(find.text('Восстановить базу данных?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('restore_confirm_button')));

      final deadline = DateTime.now().add(const Duration(seconds: 15));
      while (find.byType(LoginPage).evaluate().isEmpty) {
        if (DateTime.now().isAfter(deadline)) {
          final logText = logFile.existsSync()
              ? logFile.readAsStringSync()
              : '';
          fail('Timed out waiting for DesksApp/LoginPage. Log:\n$logText');
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(DesksApp), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        find.text(
          'База данных восстановлена из резервной копии: valid_backup.db. '
          'Войдите в учётную запись.',
        ),
        findsOneWidget,
      );
      final preRestore = tempDir
          .listSync()
          .whereType<File>()
          .where((f) => path.basename(f.path).startsWith('app.db.pre-restore-'))
          .toList();
      expect(preRestore, hasLength(1));
      expect(preRestore.single.readAsBytesSync(), <int>[10, 20, 30, 40]);
    },
  );

  testWidgets(
    'hides restore card when failure is DatabaseOpenFailed (file locked)',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('fatal_open_fail_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbPath = path.join(tempDir.path, 'app.db');
      final logPath = path.join(tempDir.path, 'desks.log');
      final fatal = buildFatalErrorApp(
        failure: DatabaseBootstrapFailure.openFailed(
          dbPath: dbPath,
          message: 'database is locked',
        ),
        dbPath: dbPath,
        logPath: logPath,
        logger: const AppLogger.noop(),
        reloadController: createAppReloadController(),
        filePicker: _StaticFilePicker(path.join(tempDir.path, 'bak.db')),
      );

      await tester.pumpWidget(fatal);
      await tester.pumpAndSettle();

      expect(
        find.text('Не удалось открыть данные. Файл базы не изменён.'),
        findsOneWidget,
      );
      expect(find.textContaining('блокировка'), findsOneWidget);
      expect(find.text('Восстановление из резервной копии'), findsNothing);
      expect(find.byKey(const Key('fatal_restore_button')), findsNothing);
    },
  );
}

final class _StaticFilePicker implements IBackupFilePicker {
  const new(this.selectedPath);

  final String selectedPath;

  @override
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  }) async {
    return Right(selectedPath);
  }
}

final class _NullSessionStorage implements ISessionStorage {
  @override
  Future<void> deleteCurrentUserId() async {}

  @override
  Future<String?> readCurrentUserId() async => null;

  @override
  Future<void> writeCurrentUserId(String userId) async {}
}
