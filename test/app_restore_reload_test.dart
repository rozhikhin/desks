import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/pages/login_page.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/presentation/pages/boards_page.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as path;

void main() {
  group('openspec/specs/settings/spec.md — Live DesksApp restore reload', () {
    late Directory tempDir;
    late String dbPath;
    late _InMemorySessionStorage sessionStorage;
    late AppReloadController reloadController;

    setUp(() async {
      await sl.reset();
      tempDir = Directory.systemTemp.createTempSync('app_restore_reload_');
      dbPath = path.join(tempDir.path, 'app.db');
      sessionStorage = _InMemorySessionStorage();
      reloadController = createAppReloadController();
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Future<void> cleanUpWidgetAndSl(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(sl.reset);
      await tester.pump(const Duration(milliseconds: 50));
    }

    Future<String> createBackupWithUser({
      required String filename,
      required String email,
      required String boardTitle,
      bool enableStartupBackup = false,
      String? backupDir,
    }) async {
      final filePath = path.join(tempDir.path, filename);
      final db = AppDatabase(NativeDatabase(File(filePath)));
      await db.settingsDao.saveBackupSettings(
        isEnabled: enableStartupBackup,
        directoryPath: backupDir ?? tempDir.path,
        backupOnStartup: enableStartupBackup,
        retentionDays: 30,
      );
      await db.close();

      final tempDb = AppDatabase(NativeDatabase(File(filePath)));
      final tempStorage = _InMemorySessionStorage();
      configureDependencies(
        database: tempDb,
        dbPath: filePath,
        sessionStorage: tempStorage,
      );
      final user = (await sl<AuthService>().register(
        email: email,
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      )).getOrElse((l) => fail('Register failed: $l'));
      await sl<BoardsService>().createBoard(
        ownerId: user.id,
        title: boardTitle,
        colorHex: '#0079BF',
      );
      await sl.reset();
      return filePath;
    }

    Future<void> pumpUntilFound(
      WidgetTester tester,
      Finder finder, {
      Duration timeout = const Duration(seconds: 15),
    }) async {
      final deadline = DateTime.now().add(timeout);
      while (finder.evaluate().isEmpty) {
        if (DateTime.now().isAfter(deadline)) {
          fail('Timed out waiting for $finder');
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets(
      'Scenario: Успешное восстановление из резервной копии (сессия сохранена) '
      '— swaps DB live, navigates to /boards, skips startup backup, '
      'shows SnackBar',
      (tester) async {
        addTearDown(() => cleanUpWidgetAndSl(tester));
        final startupBackupDir = Directory(path.join(tempDir.path, 'auto_bak'))
          ..createSync(recursive: true);

        final backupFile = (await tester.runAsync(() async {
          final file = await createBackupWithUser(
            filename: 'snapshot_a.db',
            email: 'user@example.com',
            boardTitle: 'Доска из бэкапа',
            enableStartupBackup: true,
            backupDir: startupBackupDir.path,
          );
          File(file).copySync(dbPath);
          final prepared = await DatabaseBootstrap().prepare(dbPath);
          expect(prepared.isRight(), isTrue);

          final liveDb = AppDatabase(NativeDatabase(File(dbPath)));
          final filePicker = _FixedFilePicker(file);
          configureDependencies(
            database: liveDb,
            dbPath: dbPath,
            sessionStorage: sessionStorage,
            backupFilePicker: filePicker,
            reloadController: reloadController,
          );

          final loginRes = await sl<AuthService>().login(
            email: 'user@example.com',
            password: 'Secret123!',
          );
          final loggedInUser = loginRes.getOrElse(
            (l) => fail('Login failed: $l'),
          );
          await sl<BoardsService>().createBoard(
            ownerId: loggedInUser.id,
            title: 'Временная доска',
            colorHex: '#519839',
          );
          return file;
        }))!;

        expect(backupFile, isNotEmpty);

        sl<AuthBloc>().add(const AuthEvent.started());
        await tester.pumpWidget(DesksApp(reloadController: reloadController));
        await pumpUntilFound(tester, find.byType(BoardsPage));
        await pumpUntilFound(tester, find.text('Временная доска'));
        expect(find.text('Доска из бэкапа'), findsOneWidget);

        // Navigate to Settings -> Restore.
        await tester.tap(find.byKey(const Key('app_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настройки'));
        await tester.pumpAndSettle();

        final pickBtn = find.byKey(const Key('restore_pick_file_button'));
        await tester.ensureVisible(pickBtn);
        await tester.tap(pickBtn);
        await tester.pumpAndSettle();

        final runBtn = find.byKey(const Key('restore_run_button'));
        await tester.ensureVisible(runBtn);
        await tester.tap(runBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('restore_confirm_button')));
        await pumpUntilFound(
          tester,
          find.text(
            'База данных восстановлена из резервной копии: snapshot_a.db',
          ),
        );

        expect(find.byType(BoardsPage), findsOneWidget);
        expect(find.text('Доска из бэкапа'), findsOneWidget);
        expect(find.text('Временная доска'), findsNothing);
        // Startup backup must NOT run after restore.
        expect(sl<BackupService>().currentStatus, const BackupRunStatus.idle());
        expect(startupBackupDir.listSync(), isEmpty);
      },
    );

    testWidgets(
      'Scenario: Восстановление копии без текущего пользователя переводит '
      'на экран входа и очищает осиротевшую сессию',
      (tester) async {
        addTearDown(() => cleanUpWidgetAndSl(tester));
        await tester.runAsync(() async {
          final backupWithB = await createBackupWithUser(
            filename: 'snapshot_b.db',
            email: 'user_b@example.com',
            boardTitle: 'Доска B',
          );

          final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
          configureDependencies(
            database: activeDb,
            dbPath: dbPath,
            sessionStorage: sessionStorage,
            backupFilePicker: _FixedFilePicker(backupWithB),
            reloadController: reloadController,
          );
          await sl<AuthService>().register(
            email: 'user_a@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
          );
        });

        sl<AuthBloc>().add(const AuthEvent.started());
        await tester.pumpWidget(DesksApp(reloadController: reloadController));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        await tester.tap(find.byKey(const Key('app_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настройки'));
        await tester.pumpAndSettle();

        final pickBtn = find.byKey(const Key('restore_pick_file_button'));
        await tester.ensureVisible(pickBtn);
        await tester.tap(pickBtn);
        await tester.pumpAndSettle();

        final runBtn = find.byKey(const Key('restore_run_button'));
        await tester.ensureVisible(runBtn);
        await tester.tap(runBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('restore_confirm_button')));
        await pumpUntilFound(
          tester,
          find.text(
            'База данных восстановлена из резервной копии: snapshot_b.db. '
            'Войдите в учётную запись.',
          ),
        );

        expect(find.byType(LoginPage), findsOneWidget);
        expect(await sessionStorage.readCurrentUserId(), isNull);
      },
    );

    testWidgets(
      'surfaces restoreFailed SnackBar on remounted UI when live swap fails '
      'and rolls back',
      (tester) async {
        addTearDown(() => cleanUpWidgetAndSl(tester));
        final openCount = <int>[0];
        final logFile = File(path.join(tempDir.path, 'desks.log'));
        final customController = createAppReloadController(
          logger: AppLogger(logFile: logFile),
          openDatabase: (pathArg) {
            openCount[0]++;
            // Fail opening the swapped DB (call #1 during swapAndReload),
            // succeed when reopening the rolled-back DB (call #2).
            if (openCount[0] == 1) {
              throw StateError('Simulated post-swap open error');
            }
            return AppDatabase(NativeDatabase(File(pathArg)));
          },
        );

        await tester.runAsync(() async {
          final backupPath = await createBackupWithUser(
            filename: 'snapshot_rollback.db',
            email: 'bak@example.com',
            boardTitle: 'Доска из бэкапа',
          );
          final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
          configureDependencies(
            database: activeDb,
            dbPath: dbPath,
            sessionStorage: sessionStorage,
            backupFilePicker: _FixedFilePicker(backupPath),
            reloadController: customController,
            logger: AppLogger(logFile: logFile),
          );
          await sl<AuthService>().register(
            email: 'cur@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
          );
        });

        sl<AuthBloc>().add(const AuthEvent.started());
        await tester.pumpWidget(DesksApp(reloadController: customController));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        await tester.tap(find.byKey(const Key('app_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настройки'));
        await tester.pumpAndSettle();

        final pickBtn = find.byKey(const Key('restore_pick_file_button'));
        await tester.ensureVisible(pickBtn);
        await tester.tap(pickBtn);
        await tester.pumpAndSettle();

        final runBtn = find.byKey(const Key('restore_run_button'));
        await tester.ensureVisible(runBtn);
        await tester.tap(runBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('restore_confirm_button')));
        await pumpUntilFound(
          tester,
          find.text('Не удалось восстановить базу данных из резервной копии'),
        );
        expect(find.byType(BoardsPage), findsOneWidget);
      },
    );

    testWidgets('transitions from failed rollback showFatalError to functional '
        'DatabaseFatalErrorApp with logPath and recovers via another backup', (
      tester,
    ) async {
      addTearDown(() => cleanUpWidgetAndSl(tester));
      final logFile = File(path.join(tempDir.path, 'desks.log'));
      var failNextReopen = true;
      final controller = createAppReloadController(
        logger: AppLogger(logFile: logFile),
        openDatabase: (pathArg) {
          if (failNextReopen) {
            throw StateError('Simulated catastrophic open failure');
          }
          return AppDatabase(NativeDatabase(File(pathArg)));
        },
      );

      final secondBackup = (await tester.runAsync(() async {
        final firstBak = await createBackupWithUser(
          filename: 'bak1.db',
          email: 'bak1@example.com',
          boardTitle: 'Доска 1',
        );
        final secondBak = await createBackupWithUser(
          filename: 'bak2.db',
          email: 'bak2@example.com',
          boardTitle: 'Доска 2',
        );
        final activeDb = AppDatabase(NativeDatabase(File(dbPath)));
        final picker = _SequenceFilePicker(<String>[firstBak, secondBak]);
        configureDependencies(
          database: activeDb,
          dbPath: dbPath,
          sessionStorage: sessionStorage,
          backupFilePicker: picker,
          reloadController: controller,
          logger: AppLogger(logFile: logFile),
        );
        await sl<AuthService>().register(
          email: 'cur@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
        );
        return secondBak;
      }))!;
      expect(secondBackup, isNotEmpty);

      sl<AuthBloc>().add(const AuthEvent.started());
      await tester.pumpWidget(DesksApp(reloadController: controller));
      await pumpUntilFound(tester, find.byType(BoardsPage));

      await tester.tap(find.byKey(const Key('app_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();

      final pickBtn = find.byKey(const Key('restore_pick_file_button'));
      await tester.ensureVisible(pickBtn);
      await tester.tap(pickBtn);
      await tester.pumpAndSettle();

      final runBtn = find.byKey(const Key('restore_run_button'));
      await tester.ensureVisible(runBtn);
      await tester.tap(runBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('restore_confirm_button')));
      await pumpUntilFound(tester, find.byType(DatabaseFatalErrorApp));

      expect(find.text('Не удалось запустить приложение.'), findsOneWidget);
      expect(find.text('Журнал ошибок: ${logFile.path}'), findsOneWidget);
      expect(find.text('Восстановление из резервной копии'), findsOneWidget);

      // Allow reopening on the next recovery attempt from the fatal screen.
      failNextReopen = false;

      final fatalPick = find.byKey(const Key('fatal_restore_pick_file_button'));
      await tester.ensureVisible(fatalPick);
      await tester.tap(fatalPick);
      await tester.pumpAndSettle();

      final fatalRun = find.byKey(const Key('fatal_restore_button'));
      await tester.ensureVisible(fatalRun);
      await tester.tap(fatalRun);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('restore_confirm_button')));
      await pumpUntilFound(
        tester,
        find.text(
          'База данных восстановлена из резервной копии: bak2.db. '
          'Войдите в учётную запись.',
        ),
      );
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}

final class _SequenceFilePicker implements IBackupFilePicker {
  new(this.paths);

  final List<String> paths;
  var _index = 0;

  @override
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  }) async {
    final chosen = _index < paths.length ? paths[_index] : paths.last;
    _index++;
    return Right(chosen);
  }
}

final class _FixedFilePicker implements IBackupFilePicker {
  const new(this.selectedPath);

  final String selectedPath;

  @override
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  }) async {
    return Right(selectedPath);
  }
}

final class _InMemorySessionStorage implements ISessionStorage {
  String? _userId;

  @override
  Future<void> deleteCurrentUserId() async {
    _userId = null;
  }

  @override
  Future<String?> readCurrentUserId() async => _userId;

  @override
  Future<void> writeCurrentUserId(String userId) async {
    _userId = userId;
  }
}
