import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/backup_settings.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:desks/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

final class _MockAuthService extends Mock implements AuthService;

final class _MockBackupService extends Mock implements BackupService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;

final class _MockDirectoryPicker extends Mock implements IDirectoryPicker;

final class _MockBackupFilePicker extends Mock implements IBackupFilePicker;

final class _MockUrlLauncher extends Mock implements IExternalUrlLauncher;

final _user = User(
  id: const UniqueId.fromTrustedString('550e8400-e29b-41d4-a716-446655440000'),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 12),
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
  });

  group('openspec/specs/settings/spec.md — SettingsPage', () {
    late _MockAuthService authService;
    late _MockBackupService backupService;
    late _MockUserPreferencesService preferencesService;
    late _MockDirectoryPicker directoryPicker;
    late _MockBackupFilePicker filePicker;
    late _MockUrlLauncher urlLauncher;
    late StreamController<BackupRunStatus> statusController;
    late StreamController<Either<SettingsFailure, UserPreferences>>
    prefsController;
    late AuthBloc authBloc;
    late GoRouter router;

    setUp(() {
      authService = _MockAuthService();
      backupService = _MockBackupService();
      preferencesService = _MockUserPreferencesService();
      directoryPicker = _MockDirectoryPicker();
      filePicker = _MockBackupFilePicker();
      urlLauncher = _MockUrlLauncher();
      statusController = StreamController<BackupRunStatus>.broadcast();
      prefsController =
          StreamController<
            Either<SettingsFailure, UserPreferences>
          >.broadcast();

      when(() => authService.sessionChanges)
          .thenAnswer((_) => const Stream<SessionChange>.empty());
      when(() => backupService.statusStream)
          .thenAnswer((_) => statusController.stream);
      when(() => backupService.currentStatus)
          .thenReturn(const BackupRunStatus.idle());
      when(() => backupService.isRunning).thenReturn(false);
      when(() => backupService.isRestoring).thenReturn(false);
      when(
        () => preferencesService.watchPreferences(any()),
      ).thenAnswer((_) => Stream.value(const Right(UserPreferences.defaults)));
      when(
        () => preferencesService.setShowTodayBoard(
          userId: any(named: 'userId'),
          enabled: any(named: 'enabled'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      authBloc = AuthBloc(authService)..emit(AuthState.authenticated(_user));
      router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/boards',
            builder: (_, _) => const Scaffold(body: Text('boards_root')),
          ),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
        ],
      );
    });

    tearDown(() async {
      router.dispose();
      await authBloc.close();
      await statusController.close();
      await prefsController.close();
    });

    Future<void> pumpSettings(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthService>.value(value: authService),
            RepositoryProvider<BackupService>.value(value: backupService),
            RepositoryProvider<UserPreferencesService>.value(
              value: preferencesService,
            ),
            RepositoryProvider<IDirectoryPicker>.value(value: directoryPicker),
            RepositoryProvider<IBackupFilePicker>.value(value: filePicker),
            RepositoryProvider<IExternalUrlLauncher>.value(value: urlLauncher),
          ],
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Scenario: Состояние по умолчанию на чистой установке — '
        'master checkbox off, fields & manual backup disabled, default 30 '
        'days, no TextField.maxLength', (tester) async {
      when(() => backupService.loadSettings())
          .thenAnswer((_) async => const Right(BackupSettings.defaults));

      await pumpSettings(tester);

      final enabledBox = tester.widget<CheckboxListTile>(
        find.byKey(const Key('backup_enabled_checkbox')),
      );
      final startupBox = tester.widget<CheckboxListTile>(
        find.byKey(const Key('backup_on_startup_checkbox')),
      );
      final dirField = tester.widget<TextField>(
        find.byKey(const Key('backup_directory_field')),
      );
      final daysField = tester.widget<TextField>(
        find.byKey(const Key('backup_retention_days_field')),
      );
      final pickButton = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('backup_pick_directory_button')),
      );
      final saveButton = tester.widget<FilledButton>(
        find.byKey(const Key('backup_save_button')),
      );
      final runButton = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('backup_run_now_button')),
      );

      expect(enabledBox.value, isFalse);
      expect(startupBox.value, isFalse);
      expect(startupBox.onChanged, isNull);
      expect(dirField.enabled, isFalse);
      expect(dirField.maxLength, isNull);
      expect(daysField.enabled, isFalse);
      expect(daysField.maxLength, isNull);
      expect(daysField.controller?.text, '30');
      expect(pickButton.onPressed, isNull);
      expect(runButton.onPressed, isNull);
      // Save stays enabled so user can persist the disabled state.
      expect(saveButton.onPressed, isNotNull);
    });

    testWidgets(
      'Scenario: Отключение резервного копирования — preserves visible values '
      'while disabling controls',
      (tester) async {
        const stored = BackupSettings(
          isEnabled: true,
          directoryPath: '/home/alex/backups',
          backupOnStartup: true,
          retentionDays: 14,
        );
        when(() => backupService.loadSettings())
            .thenAnswer((_) async => const Right(stored));
        when(
          () => backupService.saveSettings(
            isEnabled: false,
            directoryPath: '/home/alex/backups',
            backupOnStartup: true,
            retentionDaysInput: '14',
          ),
        ).thenAnswer((_) async => Right(stored.copyWith(isEnabled: false)));

        await pumpSettings(tester);

        expect(find.text('/home/alex/backups'), findsOneWidget);
        expect(find.text('14'), findsOneWidget);

        await tester.tap(find.byKey(const Key('backup_enabled_checkbox')));
        await tester.pump();

        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('backup_directory_field')),
              )
              .enabled,
          isFalse,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('backup_run_now_button')),
              )
              .onPressed,
          isNull,
        );

        await tester.ensureVisible(find.byKey(const Key('backup_save_button')));
        await tester.tap(find.byKey(const Key('backup_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('Настройки сохранены'), findsOneWidget);
        expect(find.text('/home/alex/backups'), findsOneWidget);
        expect(find.text('14'), findsOneWidget);
      },
    );

    testWidgets(
      'enabling backup unlocks fields, supports picker, validation, and manual '
      'backup',
      (tester) async {
        when(() => backupService.loadSettings())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        when(
          () => directoryPicker.pickDirectory(
            initialDirectory: any(named: 'initialDirectory'),
          ),
        ).thenAnswer((_) async => const Right('/home/alex/my-backups'));
        const saved = BackupSettings(
          isEnabled: true,
          directoryPath: '/home/alex/my-backups',
          backupOnStartup: true,
          retentionDays: 7,
        );
        when(
          () => backupService.saveSettings(
            isEnabled: true,
            directoryPath: '/home/alex/my-backups',
            backupOnStartup: true,
            retentionDaysInput: '7',
          ),
        ).thenAnswer((_) async => const Right(saved));
        when(() => backupService.runManualBackup()).thenAnswer(
          (_) async => Right(
            BackupResult(
              backupFilePath:
                  '/home/alex/my-backups/desks-backup-20261212T210000Z.db',
              createdAtUtc: DateTime.utc(2026, 12, 12, 21),
              deletedExpiredCount: 2,
            ),
          ),
        );

        await pumpSettings(tester);

        await tester.tap(find.byKey(const Key('backup_enabled_checkbox')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('backup_pick_directory_button')));
        await tester.pumpAndSettle();
        expect(find.text('/home/alex/my-backups'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('backup_on_startup_checkbox')),
        );
        await tester.tap(find.byKey(const Key('backup_on_startup_checkbox')));
        await tester.pump();

        await tester.enterText(
          find.byKey(const Key('backup_retention_days_field')),
          '7',
        );
        await tester.pump();

        // While edits are unsaved, manual backup button is disabled with hint.
        final runButtonFinder = find.byKey(const Key('backup_run_now_button'));
        expect(
          tester.widget<ButtonStyleButton>(runButtonFinder).onPressed,
          isNull,
        );
        expect(
          find.text('Сохраните изменения настроек перед ручным копированием'),
          findsOneWidget,
        );

        // Save first -> button unlocks and hint disappears.
        final saveButtonFinder = find.byKey(const Key('backup_save_button'));
        await tester.ensureVisible(saveButtonFinder);
        await tester.tap(saveButtonFinder);
        await tester.pumpAndSettle();

        expect(find.text('Настройки сохранены'), findsOneWidget);
        expect(
          find.text('Сохраните изменения настроек перед ручным копированием'),
          findsNothing,
        );
        expect(
          tester.widget<ButtonStyleButton>(runButtonFinder).onPressed,
          isNotNull,
        );

        await tester.ensureVisible(runButtonFinder);
        await tester.tap(runButtonFinder);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Резервная копия создана: desks-backup-20261212T210000Z.db. '
            'Удалено устаревших копий: 2.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows startup backup failure status when opened after error', (
      tester,
    ) async {
      when(() => backupService.loadSettings())
          .thenAnswer((_) async => const Right(BackupSettings.defaults));
      when(() => backupService.currentStatus).thenReturn(
        const BackupRunStatus.failed(
          trigger: BackupTrigger.startup,
          failure: BackupFailure.directoryNotAccessible(),
        ),
      );

      await pumpSettings(tester);

      expect(
        find.text(
          'Ошибка копирования при запуске: '
          'Не удалось открыть или создать каталог резервных копий',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Scenario: Раздел восстановления доступен даже при отключённом '
        'резервном копировании — validates path, supports cancel and confirm', (
      tester,
    ) async {
      when(() => backupService.loadSettings())
          .thenAnswer((_) async => const Right(BackupSettings.defaults));
      when(() => backupService.validateRestoreFilePath(''))
          .thenReturn(const Left(BackupFailure.emptyRestoreFilePath()));
      when(() => backupService.validateRestoreFilePath('relative.db'))
          .thenReturn(const Left(BackupFailure.invalidRestoreFilePath()));
      when(
        () => filePicker.pickBackupFile(
          initialDirectory: any(named: 'initialDirectory'),
        ),
      ).thenAnswer(
        (_) async =>
            const Right('/home/alex/backups/desks-backup-20261213T100000Z.db'),
      );
      when(
        () => backupService.validateRestoreFilePath(
          '/home/alex/backups/desks-backup-20261213T100000Z.db',
        ),
      ).thenReturn(
        Right(
          BackupFilePath.fromTrustedString(
            '/home/alex/backups/desks-backup-20261213T100000Z.db',
          ),
        ),
      );
      when(
        () => backupService.restoreFromBackup(
          '/home/alex/backups/desks-backup-20261213T100000Z.db',
        ),
      ).thenAnswer(
        (_) async => const Right(
          RestoreResult(
            sourceFilePath:
                '/home/alex/backups/desks-backup-20261213T100000Z.db',
            restoredSchemaVersion: 2,
            migrated: false,
          ),
        ),
      );

      await pumpSettings(tester);

      // Restore section widgets are enabled even with backup disabled.
      final restoreField = tester.widget<TextField>(
        find.byKey(const Key('restore_file_path_field')),
      );
      final pickFileBtn = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('restore_pick_file_button')),
      );
      final restoreRunBtn = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('restore_run_button')),
      );
      expect(restoreField.enabled, isTrue);
      expect(restoreField.maxLength, isNull);
      expect(pickFileBtn.onPressed, isNotNull);
      expect(restoreRunBtn.onPressed, isNotNull);

      // Empty restore path shows validation error without opening dialog.
      await tester.ensureVisible(find.byKey(const Key('restore_run_button')));
      await tester.tap(find.byKey(const Key('restore_run_button')));
      await tester.pumpAndSettle();
      expect(find.text('Укажите файл резервной копии'), findsOneWidget);
      expect(find.text('Восстановить базу данных?'), findsNothing);

      // Relative path also shows field error without opening dialog.
      await tester.enterText(
        find.byKey(const Key('restore_file_path_field')),
        'relative.db',
      );
      await tester.tap(find.byKey(const Key('restore_run_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Укажите корректный абсолютный путь к файлу'),
        findsOneWidget,
      );
      expect(find.text('Восстановить базу данных?'), findsNothing);

      // Pick backup file via native picker.
      await tester.ensureVisible(
        find.byKey(const Key('restore_pick_file_button')),
      );
      await tester.tap(find.byKey(const Key('restore_pick_file_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('/home/alex/backups/desks-backup-20261213T100000Z.db'),
        findsOneWidget,
      );

      // Open confirmation dialog and cancel -> restoreFromBackup not called.
      await tester.ensureVisible(find.byKey(const Key('restore_run_button')));
      await tester.tap(find.byKey(const Key('restore_run_button')));
      await tester.pumpAndSettle();
      expect(find.text('Восстановить базу данных?'), findsOneWidget);
      expect(
        find.textContaining('desks-backup-20261213T100000Z.db'),
        findsWidgets,
      );
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      verifyNever(() => backupService.restoreFromBackup(any()));

      // Re-open dialog and confirm -> restoreFromBackup invoked once.
      await tester.ensureVisible(find.byKey(const Key('restore_run_button')));
      await tester.tap(find.byKey(const Key('restore_run_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('restore_confirm_button')));
      await tester.pumpAndSettle();
      verify(
        () => backupService.restoreFromBackup(
          '/home/alex/backups/desks-backup-20261213T100000Z.db',
        ),
      ).called(1);
    });

    testWidgets(
      'surfaces restore failure inside RestoreConfirmDialog and allows cancel',
      (tester) async {
        when(() => backupService.loadSettings())
            .thenAnswer((_) async => const Right(BackupSettings.defaults));
        when(() => backupService.validateRestoreFilePath('/tmp/bad.db'))
            .thenReturn(Right(BackupFilePath.fromTrustedString('/tmp/bad.db')));
        when(() => backupService.restoreFromBackup('/tmp/bad.db')).thenAnswer(
          (_) async => const Left(BackupFailure.invalidBackupFile()),
        );

        await pumpSettings(tester);
        await tester.enterText(
          find.byKey(const Key('restore_file_path_field')),
          '/tmp/bad.db',
        );
        await tester.ensureVisible(find.byKey(const Key('restore_run_button')));
        await tester.tap(find.byKey(const Key('restore_run_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('restore_confirm_button')));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(
              'Выбранный файл не является корректной резервной копией Desks',
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();
        expect(find.text('Восстановить базу данных?'), findsNothing);
        // Also visible on SettingsPage card after cancelling the dialog.
        expect(
          find.text(
            'Выбранный файл не является корректной резервной копией Desks',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Scenario: Настройка «Формировать список Сегодня» по умолчанию '
        'выключена; Scenario: Независимое включение при отключённом бэкапе и '
        'отображение ошибки БД', (tester) async {
      when(() => backupService.loadSettings())
          .thenAnswer((_) async => const Right(BackupSettings.defaults));

      await pumpSettings(tester);

      final switchFinder = find.byKey(const Key('today_board_switch'));
      expect(switchFinder, findsOneWidget);
      expect(find.text('Формировать список Сегодня'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);

      // Make backup section have unsaved invalid state and keep backup off.
      await tester.tap(find.byKey(const Key('backup_enabled_checkbox')));
      await tester.pump();

      // Toggling Today board works independently and saves immediately.
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      verify(
        () => preferencesService.setShowTodayBoard(
          userId: _user.id,
          enabled: true,
        ),
      ).called(1);
      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

      // When DB save fails, switch rolls back and shows error text.
      when(
        () => preferencesService.setShowTodayBoard(
          userId: _user.id,
          enabled: false,
        ),
      ).thenAnswer((_) async => const Left(SettingsFailure.databaseFailure()));

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);
      expect(
        find.text('Не удалось сохранить или прочитать настройки'),
        findsOneWidget,
      );
    });
  });
}
