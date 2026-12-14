import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/app.dart';
import 'package:desks/core/config/app_info.dart';
import 'package:desks/core/database/app_database.dart' hide Card;
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/pages/login_page.dart';
import 'package:desks/features/auth/presentation/pages/register_page.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/pages/board_detail_page.dart';
import 'package:desks/features/kanban/presentation/pages/boards_page.dart';
import 'package:desks/features/kanban/presentation/pages/today_board_page.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/domain/backup_filename_policy.dart';
import 'package:desks/features/settings/presentation/pages/settings_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;

const _password = 'Secret123!';
const _green = Color(0xFF519839);
const _registrationSessionMessage =
    'Аккаунт создан, но сессия не сохранена. Войдите с теми же данными.';
const _uiTimeout = Duration(seconds: 20);
const _authTimeout = Duration(seconds: 60);

final _boardPath = RegExp(r'^/boards/[^/]+$');

Directory? _tempDir;
late String _dbPath;
late _FakeSessionStorage _session;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _session = _FakeSessionStorage();
    final dir = Directory.systemTemp.createTempSync('desks_e2e_');
    _tempDir = dir;
    _dbPath = path.join(dir.path, 'app.db');
  });

  tearDown(() async {
    // Unmounting happens in [launch]'s addTearDown. A top-level tearDown runs
    // after LiveTestWidgetsFlutterBinding.postTest, when pump() is illegal.
    await sl.reset();
    deleteTempDir();
  });

  group('openspec/specs — сквозные integration_test', () {
    testWidgets('auth/spec.md Scenario: Успешная регистрация; '
        'kanban/boards.md Scenario: Пустой список, Успешное создание; '
        'kanban/lists.md Scenario: Нет колонок, Первая колонка; '
        'kanban/cards.md Scenario: Первая карточка колонки; '
        'auth/spec.md Scenario: Сессия жива', (tester) async {
      await launch(tester);
      expect(currentRoute(), '/login');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(textWidget('Создать аккаунт'), findsOneWidget);
      expect(_session.currentUserId, isNull);

      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'work@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );
      expect(currentRoute(), '/boards');
      expect(find.byType(BoardsPage), findsOneWidget);
      expect(textWidget('Создайте первую доску'), findsOneWidget);
      expect(_session.currentUserId, isNotNull);
      final userId = _session.currentUserId;

      await createBoard(tester, title: 'Работа', colorLabel: 'Зелёный');
      expect(currentRoute(), '/boards');
      expect(textWidget('У вас пока нет досок'), findsNothing);
      expectPainted(_green);

      await openBoard(tester, 'Работа');
      expect(textWidget('На доске пока нет колонок'), findsOneWidget);
      expect(textWidget('Добавьте первую колонку'), findsOneWidget);

      await createList(tester, 'Сделать');
      expect(textWidget('Сделать'), findsOneWidget);
      expect(textWidget('На доске пока нет колонок'), findsNothing);

      await createCard(tester, title: 'Позвонить', description: 'До пятницы');
      expect(textWidget('Позвонить'), findsOneWidget);
      expect(textWidget('До пятницы'), findsOneWidget);
      expect(textWidget('Новая карточка'), findsNothing);

      await restart(tester);
      await pumpUntilFound(tester, textWidget('Работа'));
      expect(currentRoute(), '/boards');
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(BoardsPage), findsOneWidget);
      expect(_session.currentUserId, userId);
      expectPainted(_green);

      await openBoard(tester, 'Работа');
      expect(textWidget('Работа'), findsOneWidget);
      expect(textWidget('Сделать'), findsOneWidget);
      expect(textWidget('Позвонить'), findsOneWidget);
      expect(textWidget('До пятницы'), findsOneWidget);
    }, timeout: const Timeout(Duration(minutes: 3)));

    testWidgets('auth/spec.md Scenario: Нажата кнопка «Выйти»; '
        'Requirement: Вход — Scenario: Успешный вход', (tester) async {
      await launch(tester);
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'home@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );
      expect(_session.currentUserId, isNotNull);
      final userId = _session.currentUserId;

      await createBoard(tester, title: 'Дом');
      expect(textWidget('Дом'), findsOneWidget);

      await tapText(tester, 'Выйти');
      await pumpUntilFound(tester, textWidget('Войти'));
      expect(_session.currentUserId, isNull);
      expect(currentRoute(), '/login');
      expect(find.byType(LoginPage), findsOneWidget);

      await restart(tester);
      await pumpUntilFound(tester, textWidget('Войти'));
      expect(_session.currentUserId, isNull);
      expect(currentRoute(), '/login');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(textWidget('Дом'), findsNothing);

      await submitLogin(
        tester,
        email: '  Home@Example.com  ',
        password: _password,
      );
      await pumpUntilFound(tester, textWidget('Дом'), timeout: _authTimeout);
      expect(_session.currentUserId, userId);
      expect(currentRoute(), '/boards');
      expect(find.byType(BoardsPage), findsOneWidget);
      expect(textWidget('У вас пока нет досок'), findsNothing);
    }, timeout: const Timeout(Duration(minutes: 3)));

    testWidgets(
      'auth/spec.md Scenario: Пользователь создан, но сессия не сохранена; '
      'Requirement: Вход — Scenario: Успешный вход',
      (tester) async {
        await launch(tester);
        _session.failWrites = true;

        await openRegister(tester);
        await submitRegister(
          tester,
          email: 'partial@example.com',
          password: _password,
        );
        await pumpUntilFound(
          tester,
          textWidget(_registrationSessionMessage),
          timeout: _authTimeout,
        );
        expect(_session.currentUserId, isNull);
        expect(currentRoute(), '/login');
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(RegisterPage), findsNothing);
        expect(textWidget(_registrationSessionMessage), findsOneWidget);

        _session.failWrites = false;
        await submitLogin(
          tester,
          email: 'partial@example.com',
          password: _password,
        );
        await pumpUntilFound(
          tester,
          textWidget('У вас пока нет досок'),
          timeout: _authTimeout,
        );
        expect(_session.currentUserId, isNotNull);
        expect(currentRoute(), '/boards');
        expect(find.byType(BoardsPage), findsOneWidget);
        expect(textWidget('Создайте первую доску'), findsOneWidget);
        expect(textWidget(_registrationSessionMessage), findsNothing);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    testWidgets(
      'settings/spec.md — меню «О программе», настройки, ручное и стартовое '
      'резервное копирование с удалением устаревших копий и отключением',
      (tester) async {
        await launch(tester);
        await openRegister(tester);
        await submitRegister(
          tester,
          email: 'backup@example.com',
          password: _password,
        );
        await pumpUntilFound(
          tester,
          textWidget('У вас пока нет досок'),
          timeout: _authTimeout,
        );

        // Open menu -> About dialog shows current version.
        await tapFinder(tester, find.byKey(const Key('app_menu_button')));
        await pumpUntilFound(tester, textWidget('О программе'));
        await tapText(tester, 'О программе');
        await pumpUntilFound(tester, textWidget('Версия ${AppInfo.version}'));
        await tapText(tester, 'Закрыть');
        await tester.pump(const Duration(milliseconds: 300));

        // Open menu -> Settings.
        await tapFinder(tester, find.byKey(const Key('app_menu_button')));
        await pumpUntilFound(tester, textWidget('Настройки'));
        await tapText(tester, 'Настройки');
        await pumpUntilFound(tester, find.byType(SettingsPage));
        await pumpUntilFound(
          tester,
          find.byKey(const Key('backup_enabled_checkbox')),
        );

        final backupDir = Directory(path.join(_tempDir!.path, 'e2e_backups'))
          ..createSync(recursive: true);
        const devPolicy = BackupFilenamePolicy(
          prefix: BackupFilenamePolicy.devPrefix,
        );
        final expiredManual = File(
          path.join(
            backupDir.path,
            devPolicy.formatFilename(
              DateTime.now().toUtc().subtract(const Duration(days: 40)),
            ),
          ),
        )..writeAsStringSync('expired-before-manual');
        final keepOther = File(path.join(backupDir.path, 'readme.txt'))
          ..writeAsStringSync('keep');

        // Enable backups, set dir + startup checkbox, keep default 30 days.
        await tapFinder(
          tester,
          find.byKey(const Key('backup_enabled_checkbox')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await enterLabeled(
          tester,
          'Каталог для резервных копий',
          backupDir.path,
        );
        await tapFinder(
          tester,
          find.byKey(const Key('backup_on_startup_checkbox')),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Unsaved changes disable manual backup until explicitly saved.
        expect(
          textWidget('Сохраните изменения настроек перед ручным копированием'),
          findsOneWidget,
        );
        await tapFinder(tester, find.byKey(const Key('backup_save_button')));
        await pumpUntilFound(tester, textWidget('Настройки сохранены'));

        // Manual backup creates copy and prunes expired copy.
        await tapFinder(tester, find.byKey(const Key('backup_run_now_button')));
        await pumpUntilFound(
          tester,
          find.textContaining('Резервная копия создана:'),
          timeout: _authTimeout,
        );
        expect(expiredManual.existsSync(), isFalse);
        expect(keepOther.existsSync(), isTrue);
        expect(_backupDbFiles(backupDir), hasLength(1));

        // Seed another expired file and restart -> startup backup runs
        // and prunes it.
        final expiredStartup = File(
          path.join(
            backupDir.path,
            devPolicy.formatFilename(
              DateTime.now().toUtc().subtract(const Duration(days: 35)),
            ),
          ),
        )..writeAsStringSync('expired-before-startup');

        await restart(tester);
        await pumpUntilFound(tester, textWidget('У вас пока нет досок'));
        final deadline = DateTime.now().add(_uiTimeout);
        while (sl<BackupService>().currentStatus is BackupRunIdle ||
            sl<BackupService>().currentStatus is BackupRunRunning) {
          if (DateTime.now().isAfter(deadline)) {
            fail('Startup backup did not finish');
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(sl<BackupService>().currentStatus, isA<BackupRunSucceeded>());
        expect(expiredStartup.existsSync(), isFalse);
        expect(_backupDbFiles(backupDir).length, greaterThanOrEqualTo(2));

        // Disable master checkbox, save, restart -> no new backup created.
        final countBeforeDisable = _backupDbFiles(backupDir).length;
        await tapFinder(tester, find.byKey(const Key('app_menu_button')));
        await pumpUntilFound(tester, textWidget('Настройки'));
        await tapText(tester, 'Настройки');
        await pumpUntilFound(
          tester,
          find.byKey(const Key('backup_enabled_checkbox')),
        );
        await tapFinder(
          tester,
          find.byKey(const Key('backup_enabled_checkbox')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tapFinder(tester, find.byKey(const Key('backup_save_button')));
        await pumpUntilFound(tester, textWidget('Настройки сохранены'));

        await restart(tester);
        await pumpUntilFound(tester, textWidget('У вас пока нет досок'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(sl<BackupService>().currentStatus, const BackupRunStatus.idle());
        expect(_backupDbFiles(backupDir), hasLength(countBeforeDisable));
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    testWidgets('settings/spec.md — сквозное восстановление БД из резервной копии '
        '(живая перезагрузка, защитная копия pre-restore и редирект на /login '
        'при отсутствии пользователя)', (tester) async {
      // 1. Seed user A with board 'Проект А', list, card, and create a backup.
      await launch(tester);
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'owner_a@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );
      await createBoard(tester, title: 'Проект А');
      await openBoard(tester, 'Проект А');
      await createList(tester, 'Сделать');
      await createCard(
        tester,
        title: 'Задача из бэкапа',
        description: 'Описание из бэкапа',
      );
      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(tester, textWidget('Проект А'));

      final backupDir = Directory(path.join(_tempDir!.path, 'restore_e2e'))
        ..createSync(recursive: true);
      await tapFinder(tester, find.byKey(const Key('app_menu_button')));
      await pumpUntilFound(tester, textWidget('Настройки'));
      await tapText(tester, 'Настройки');
      await pumpUntilFound(
        tester,
        find.byKey(const Key('backup_enabled_checkbox')),
      );
      await tapFinder(tester, find.byKey(const Key('backup_enabled_checkbox')));
      await tester.pump(const Duration(milliseconds: 200));
      await enterLabeled(tester, 'Каталог для резервных копий', backupDir.path);
      await tapFinder(tester, find.byKey(const Key('backup_save_button')));
      await pumpUntilFound(tester, textWidget('Настройки сохранены'));

      await tapFinder(tester, find.byKey(const Key('backup_run_now_button')));
      await pumpUntilFound(
        tester,
        find.textContaining('Резервная копия создана:'),
        timeout: _authTimeout,
      );
      final backupA = _backupDbFiles(backupDir).single;

      // 2. Disable backup and create a temporary board after backup.
      await tapFinder(tester, find.byKey(const Key('backup_enabled_checkbox')));
      await tester.pump(const Duration(milliseconds: 200));
      await tapFinder(tester, find.byKey(const Key('backup_save_button')));
      await pumpUntilFound(tester, textWidget('Настройки сохранены'));

      await tapFinder(tester, find.byTooltip('Назад'));
      await pumpUntilFound(tester, textWidget('Проект А'));
      await tapFinder(tester, find.byTooltip('Создать доску'));
      await pumpUntilFound(tester, textWidget('Создать доску'));
      await enterLabeled(tester, 'Название', 'Лишняя доска');
      await tapText(tester, 'Создать');
      await pumpUntilFound(tester, textWidget('Лишняя доска'));

      // 3. Open Settings (even with backup disabled!) and restore backupA.
      await tapFinder(tester, find.byKey(const Key('app_menu_button')));
      await pumpUntilFound(tester, textWidget('Настройки'));
      await tapText(tester, 'Настройки');
      await pumpUntilFound(
        tester,
        find.byKey(const Key('restore_file_path_field')),
      );
      await enterLabeled(tester, 'Файл резервной копии', backupA.path);
      await tapFinder(tester, find.byKey(const Key('restore_run_button')));
      await pumpUntilFound(tester, textWidget('Восстановить базу данных?'));
      await tapFinder(tester, find.byKey(const Key('restore_confirm_button')));

      await pumpUntilFound(
        tester,
        textWidget(
          'База данных восстановлена из резервной копии: '
          '${path.basename(backupA.path)}',
        ),
        timeout: _authTimeout,
      );
      expect(currentRoute(), '/boards');
      expect(textWidget('Проект А'), findsOneWidget);
      expect(textWidget('Лишняя доска'), findsNothing);

      final safetyCopies = _tempDir!
          .listSync()
          .whereType<File>()
          .where(
            (file) =>
                path.basename(file.path).startsWith('app.db.pre-restore-'),
          )
          .toList();
      expect(safetyCopies, hasLength(1));

      // 4. Create an isolated backup for user B, switch back to A, then
      // restore B's backup -> orphaned session cleared, redirected to /login.
      await tapText(tester, 'Выйти');
      await pumpUntilFound(tester, textWidget('Войти'));
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'owner_b@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );
      await createBoard(tester, title: 'Доска Б');
      final backupBPath = path.join(backupDir.path, 'backup_only_b.db');
      final dbHandle = sl<AppDatabase>();
      await dbHandle.customStatement(
        "DELETE FROM users WHERE email = 'owner_a@example.com';",
      );
      // Copy via SQLite Online Backup API (WAL-safe) into backupBPath.
      await dbHandle.customStatement("VACUUM INTO '$backupBPath';");

      // Register owner_c, then restore backupBPath -> redirects to /login!
      await tapText(tester, 'Выйти');
      await pumpUntilFound(tester, textWidget('Войти'));
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'owner_c@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );

      await tapFinder(tester, find.byKey(const Key('app_menu_button')));
      await pumpUntilFound(tester, textWidget('Настройки'));
      await tapText(tester, 'Настройки');
      await pumpUntilFound(
        tester,
        find.byKey(const Key('restore_file_path_field')),
      );
      await enterLabeled(tester, 'Файл резервной копии', backupBPath);
      await tapFinder(tester, find.byKey(const Key('restore_run_button')));
      await pumpUntilFound(tester, textWidget('Восстановить базу данных?'));
      await tapFinder(tester, find.byKey(const Key('restore_confirm_button')));

      await pumpUntilFound(
        tester,
        textWidget(
          'База данных восстановлена из резервной копии: backup_only_b.db. '
          'Войдите в учётную запись.',
        ),
        timeout: _authTimeout,
      );
      expect(currentRoute(), '/login');
      expect(_session.currentUserId, isNull);

      await submitLogin(
        tester,
        email: 'owner_b@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('Доска Б'),
        timeout: _authTimeout,
      );
      expect(currentRoute(), '/boards');
    }, timeout: const Timeout(Duration(minutes: 4)));

    testWidgets(
      'kanban/boards,lists,cards.md — полная ширина карточек, минимальный '
      'отступ, меню и цвета доски, колонки и карточки '
      '(включая рестарт и сброс)',
      (tester) async {
        await launch(tester);
        await openRegister(tester);
        await submitRegister(
          tester,
          email: 'colors@example.com',
          password: _password,
        );
        await pumpUntilFound(
          tester,
          textWidget('У вас пока нет досок'),
          timeout: _authTimeout,
        );

        await createBoard(tester, title: 'Цвета');
        await openBoard(tester, 'Цвета');
        await createList(tester, 'План');
        await createCard(tester, title: 'А', description: '');
        await createCard(
          tester,
          title: 'Очень длинная карточка для проверки ширины',
          description: 'Описание второй карточки',
        );

        final shortCard = find.ancestor(
          of: textWidget('А'),
          matching: find.byType(Card),
        );
        final longCard = find.ancestor(
          of: textWidget('Очень длинная карточка для проверки ширины'),
          matching: find.byType(Card),
        );
        final shortRect = tester.getRect(shortCard);
        final longRect = tester.getRect(longCard);
        expect(shortRect.width, 264.0);
        expect(longRect.width, 264.0);
        expect(longRect.top - shortRect.bottom, lessThanOrEqualTo(8.0));

        // 1. Change board color via board_menu_button -> Фиолетовый (#89609E).
        await tapFinder(tester, find.byKey(const Key('board_menu_button')));
        await pumpUntilFound(tester, textWidget('Изменить цвет'));
        await tapText(tester, 'Изменить цвет');
        await pumpUntilFound(tester, textWidget('Цвет доски'));
        await tapFinder(tester, find.widgetWithText(ChoiceChip, 'Фиолетовый'));
        await tester.pump();
        await tapText(tester, 'Сохранить');
        await pumpUntilFound(
          tester,
          find.byWidgetPredicate(
            (widget) =>
                widget is AppBar &&
                widget.backgroundColor == const Color(0xFF89609E),
          ),
        );

        // 2. Change column color via column menu -> Оранжевый (#D29034).
        await tapFinder(tester, find.byTooltip('Действия с колонкой'));
        await pumpUntilFound(tester, textWidget('Изменить цвет'));
        await tapText(tester, 'Изменить цвет');
        await pumpUntilFound(tester, textWidget('Цвет колонки'));
        await tapFinder(tester, find.widgetWithText(ChoiceChip, 'Оранжевый'));
        await tester.pump();
        await tapText(tester, 'Сохранить');
        await pumpUntilFound(
          tester,
          find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.key.toString().contains('column-color-strip-'),
          ),
        );

        // 3. Change first card color via card menu -> Красный (#B04632).
        await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
        await pumpUntilFound(tester, textWidget('Изменить цвет'));
        await tapText(tester, 'Изменить цвет');
        await pumpUntilFound(tester, textWidget('Цвет карточки'));
        await tapFinder(tester, find.widgetWithText(ChoiceChip, 'Красный'));
        await tester.pump();
        await tapText(tester, 'Сохранить');
        await pumpUntilFound(
          tester,
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.key.toString().contains('card-color-strip-'),
          ),
        );

        // 4. Restart and verify persisted colors.
        await restart(tester);
        await pumpUntilFound(tester, textWidget('Цвета'));
        expectPainted(const Color(0xFF89609E));

        await openBoard(tester, 'Цвета');
        expect(
          tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
          const Color(0xFF89609E),
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.key.toString().contains('column-color-strip-'),
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.key.toString().contains('card-color-strip-'),
          ),
          findsOneWidget,
        );

        // 5. Reset card color via card menu -> Без цвета.
        await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
        await pumpUntilFound(tester, textWidget('Изменить цвет'));
        await tapText(tester, 'Изменить цвет');
        await pumpUntilFound(tester, textWidget('Цвет карточки'));
        await tapFinder(tester, find.widgetWithText(ChoiceChip, 'Без цвета'));
        await tester.pump();
        await tapText(tester, 'Сохранить');
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Цвет карточки'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.key.toString().contains('card-color-strip-'),
          ),
          findsNothing,
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    testWidgets('перетаскивание досок на /boards, перенос карточки на другую доску и '
        'копирование карточки сохраняются после перезапуска', (tester) async {
      await launch(tester);
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'dnd_move_copy@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );

      // 1. Create 3 boards: newest is prepended (Гамма, Бета, Альфа).
      await createBoard(tester, title: 'Альфа', colorLabel: 'Синий');
      await createAdditionalBoard(tester, title: 'Бета', colorLabel: 'Зелёный');
      await createAdditionalBoard(
        tester,
        title: 'Гамма',
        colorLabel: 'Оранжевый',
      );

      expect(
        tester.getTopLeft(textWidget('Гамма')).dx,
        lessThan(tester.getTopLeft(textWidget('Бета')).dx),
      );
      expect(
        tester.getTopLeft(textWidget('Бета')).dx,
        lessThan(tester.getTopLeft(textWidget('Альфа')).dx),
      );

      // 2. Drag 'Альфа' onto left half of 'Гамма' -> order: Альфа, Гамма, Бета.
      final from = tester.getCenter(textWidget('Альфа'));
      final gammaCard = find
          .ancestor(of: textWidget('Гамма'), matching: find.byType(Material))
          .first;
      final to = tester.getTopLeft(gammaCard).translate(24, 60);
      final gesture = await tester.startGesture(
        from,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await gesture.moveTo(to);
      await tester.pump();
      expect(find.byKey(boardInsertionIndicatorKey), findsOneWidget);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        tester.getTopLeft(textWidget('Альфа')).dx,
        lessThan(tester.getTopLeft(textWidget('Гамма')).dx),
      );
      expect(
        tester.getTopLeft(textWidget('Гамма')).dx,
        lessThan(tester.getTopLeft(textWidget('Бета')).dx),
      );

      // 3. Restart and verify persisted board order.
      await restart(tester);
      await pumpUntilFound(tester, textWidget('Альфа'));
      expect(
        tester.getTopLeft(textWidget('Альфа')).dx,
        lessThan(tester.getTopLeft(textWidget('Гамма')).dx),
      );
      expect(
        tester.getTopLeft(textWidget('Гамма')).dx,
        lessThan(tester.getTopLeft(textWidget('Бета')).dx),
      );

      // 4. Seed 'Бета' with target column 'Приёмка'.
      await openBoard(tester, 'Бета');
      await createList(tester, 'Приёмка');
      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(tester, textWidget('Альфа'));

      // 5. On 'Альфа', create list and colored card, then copy in same column.
      await openBoard(tester, 'Альфа');
      await createList(tester, 'Сделать');
      await createCard(tester, title: 'Задача', description: 'Важная деталь');

      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Изменить цвет'));
      await tapText(tester, 'Изменить цвет');
      await pumpUntilFound(tester, textWidget('Цвет карточки'));
      await tapFinder(tester, find.widgetWithText(ChoiceChip, 'Красный'));
      await tester.pump();
      await tapText(tester, 'Сохранить');
      await pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.key.toString().contains('card-color-strip-'),
        ),
      );

      // Copy in same column (confirm button active by default).
      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Копировать'));
      await tapText(tester, 'Копировать');
      await pumpUntilFound(tester, textWidget('Копировать карточку'));
      await tapText(tester, 'Копировать');
      await tester.pump(const Duration(milliseconds: 500));
      expect(textWidget('Задача'), findsNWidgets(2));
      expect(textWidget('Важная деталь'), findsNWidgets(2));

      // 6. Copy card to 'Бета' -> 'Приёмка'.
      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Копировать'));
      await tapText(tester, 'Копировать');
      await pumpUntilFound(tester, textWidget('Копировать карточку'));
      await tapFinder(tester, find.byKey(const Key('transfer_board_dropdown')));
      await pumpUntilFound(tester, textWidget('Бета').last);
      await tapFinder(tester, textWidget('Бета').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tapText(tester, 'Копировать');
      await tester.pump(const Duration(milliseconds: 500));
      expect(textWidget('Задача'), findsNWidgets(2));

      // 7. Move one card to 'Бета' -> 'Приёмка'.
      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Переместить'));
      await tapText(tester, 'Переместить');
      await pumpUntilFound(tester, textWidget('Переместить карточку'));
      await tapFinder(tester, find.byKey(const Key('transfer_board_dropdown')));
      await pumpUntilFound(tester, textWidget('Бета').last);
      await tapFinder(tester, textWidget('Бета').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tapText(tester, 'Переместить');
      await tester.pump(const Duration(milliseconds: 500));
      expect(textWidget('Задача'), findsOneWidget);

      // 8. Restart and verify persisted cards on both boards.
      await restart(tester);
      await pumpUntilFound(tester, textWidget('Альфа'));
      await openBoard(tester, 'Альфа');
      expect(textWidget('Задача'), findsOneWidget);
      expect(textWidget('Важная деталь'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.key.toString().contains('card-color-strip-'),
        ),
        findsOneWidget,
      );

      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(tester, textWidget('Бета'));
      await openBoard(tester, 'Бета');
      expect(textWidget('Задача'), findsNWidgets(2));
      expect(textWidget('Важная деталь'), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.key.toString().contains('card-color-strip-'),
        ),
        findsNWidgets(2),
      );
    }, timeout: const Timeout(Duration(minutes: 3)));

    testWidgets(
      'settings/spec.md Scenario: Независимое включение Сегодня; '
      'kanban/boards.md Requirement: Виртуальная доска «Сегодня» — полный E2E',
      (tester) async {
        await launch(tester);
        await openRegister(tester);
        await submitRegister(
          tester,
          email: 'today@example.com',
          password: _password,
        );
        await pumpUntilFound(
          tester,
          textWidget('У вас пока нет досок'),
          timeout: _authTimeout,
        );

        // 1. Open /settings, verify Today switch is off by default and works
        // independently while backup is disabled.
        await tapFinder(tester, find.byKey(const Key('app_menu_button')));
        await pumpUntilFound(tester, textWidget('Настройки'));
        await tapText(tester, 'Настройки');
        await pumpUntilFound(tester, find.byType(SettingsPage));

        final todaySwitch = find.byKey(const Key('today_board_switch'));
        await pumpUntilFound(tester, todaySwitch);
        expect(tester.widget<SwitchListTile>(todaySwitch).value, isFalse);
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const Key('backup_enabled_checkbox')),
              )
              .value,
          isFalse,
        );

        await tapFinder(tester, todaySwitch);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<SwitchListTile>(todaySwitch).value, isTrue);

        // Navigate back to /boards.
        await tapFinder(tester, find.byTooltip('Назад'));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        // 2. Red Today tile appears in top-left even with 0 user boards.
        final todayTile = find.byKey(
          const ValueKey<String>('today-board-tile'),
        );
        await pumpUntilFound(tester, todayTile);
        expect(
          tester.widget<Material>(todayTile).color,
          colorFromBoardHex('#B04632'),
        );
        expect(
          find.descendant(
            of: todayTile,
            matching: find.byTooltip('Действия с доской'),
          ),
          findsNothing,
        );
        expect(textWidget('Создайте первую доску'), findsOneWidget);

        // 3. Open Today -> empty state -> return via К доскам.
        await tapFinder(tester, todayTile);
        await pumpUntilFound(tester, find.byType(TodayBoardPage));
        expect(currentRoute(), '/boards/today');
        expect(textWidget('На сегодня нет задач в работе'), findsOneWidget);
        await tapText(tester, 'К доскам');
        await pumpUntilFound(tester, find.byType(BoardsPage));

        // 4. Create 3 boards: Идеи (no В работе), Личное (в работе),
        // Работа (В работе).
        await createBoard(tester, title: 'Идеи', colorLabel: 'Фиолетовый');
        await openBoard(tester, 'Идеи');
        await createList(tester, 'Заметки');
        await createCard(tester, title: 'Мысль', description: '');
        await tapFinder(tester, find.byTooltip('К доскам'));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        await createAdditionalBoard(
          tester,
          title: 'Личное',
          colorLabel: 'Зелёный',
        );
        await openBoard(tester, 'Личное');
        await createList(tester, 'в работе');
        await createCard(tester, title: 'Купить молоко', description: '');
        await tapFinder(tester, find.byTooltip('К доскам'));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        await createAdditionalBoard(
          tester,
          title: 'Работа',
          colorLabel: 'Синий',
        );
        await openBoard(tester, 'Работа');
        await createList(tester, 'В работе');
        await createCard(
          tester,
          title: 'Отчёт',
          description: 'Подготовить презентацию',
        );

        // Verify 'Сегодня' is NOT in transfer board dropdown.
        await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
        await pumpUntilFound(tester, textWidget('Переместить'));
        await tapText(tester, 'Переместить');
        await pumpUntilFound(tester, textWidget('Переместить карточку'));
        await tapFinder(
          tester,
          find.byKey(const Key('transfer_board_dropdown')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(textWidget('Сегодня'), findsNothing);
        await tapFinder(tester, textWidget('Работа').last);
        await tester.pump(const Duration(milliseconds: 300));
        await tapText(tester, 'Отмена');
        await tester.pump(const Duration(milliseconds: 300));

        await tapFinder(tester, find.byTooltip('К доскам'));
        await pumpUntilFound(tester, find.byType(BoardsPage));

        // 5. Open Today: red header, only Работа & Личное in board order,
        // no menus.
        await tapFinder(tester, todayTile);
        await pumpUntilFound(tester, find.byType(TodayBoardPage));
        expect(textWidget('Работа'), findsOneWidget);
        expect(textWidget('Личное'), findsOneWidget);
        expect(textWidget('Идеи'), findsNothing);
        expect(
          tester.getTopLeft(textWidget('Работа')).dx,
          lessThan(tester.getTopLeft(textWidget('Личное')).dx),
        );
        expect(find.byTooltip('Действия с доской'), findsNothing);
        expect(find.byTooltip('Действия с колонкой'), findsNothing);
        expect(find.byTooltip('Действия с карточкой'), findsNothing);
        expect(textWidget('Добавить колонку'), findsNothing);
        expect(textWidget('Добавить карточку'), findsNothing);

        // 6. Tap card 'Отчёт' -> preview dialog -> Перейти к доске -> Работа.
        await tapText(tester, 'Отчёт');
        await pumpUntilFound(tester, textWidget('Доска: Работа'));
        expect(find.byType(TextField), findsNothing);
        await tapText(tester, 'Перейти к доске');
        await pumpUntilFound(tester, find.byType(BoardDetailPage));

        // 7. Create another card in Работа -> В работе and check Today reacts.
        await createCard(tester, title: 'Финальный созвон', description: '');
        await tapFinder(tester, find.byTooltip('К доскам'));
        await pumpUntilFound(tester, todayTile);
        await tapFinder(tester, todayTile);
        await pumpUntilFound(tester, textWidget('Финальный созвон'));
        expect(textWidget('Отчёт'), findsOneWidget);
        expect(textWidget('Купить молоко'), findsOneWidget);

        // 8. Restart app -> Today preference & projection persist.
        await restart(tester);
        await pumpUntilFound(tester, todayTile);
        expect(
          tester.getTopLeft(todayTile).dx,
          lessThan(tester.getTopLeft(textWidget('Работа')).dx),
        );
        await tapFinder(tester, todayTile);
        await pumpUntilFound(tester, textWidget('Финальный созвон'));

        // 9. Disable Today in /settings -> tile disappears from /boards.
        await tapFinder(tester, find.byKey(const Key('app_menu_button')));
        await pumpUntilFound(tester, textWidget('Настройки'));
        await tapText(tester, 'Настройки');
        await pumpUntilFound(tester, todaySwitch);
        await tapFinder(tester, todaySwitch);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<SwitchListTile>(todaySwitch).value, isFalse);

        await tapFinder(tester, find.byTooltip('Назад'));
        await pumpUntilFound(tester, find.byType(BoardsPage));
        expect(todayTile, findsNothing);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    testWidgets('kanban/cards.md Requirement: Чек-лист подзадач и прогресс; '
        'kanban/boards.md Виртуальная доска «Сегодня» — полный E2E чек-листов', (
      tester,
    ) async {
      await launch(tester);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'checklists@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );

      // 1. Enable Today board in /settings so /boards/today reacts too.
      await tapFinder(tester, find.byKey(const Key('app_menu_button')));
      await pumpUntilFound(tester, textWidget('Настройки'));
      await tapText(tester, 'Настройки');
      await pumpUntilFound(tester, find.byType(SettingsPage));
      final todaySwitch = find.byKey(const Key('today_board_switch'));
      await pumpUntilFound(tester, todaySwitch);
      await tapFinder(tester, todaySwitch);
      await tester.pump(const Duration(milliseconds: 300));
      await tapFinder(tester, find.byTooltip('Назад'));
      await pumpUntilFound(tester, find.byType(BoardsPage));

      // 2. Create boards 'Релиз' (list 'В работе') and 'Архив' (list 'Готово').
      await createBoard(tester, title: 'Релиз', colorLabel: 'Синий');
      await createAdditionalBoard(
        tester,
        title: 'Архив',
        colorLabel: 'Зелёный',
      );
      await openBoard(tester, 'Архив');
      await createList(tester, 'Готово');
      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(tester, textWidget('Релиз'));

      await openBoard(tester, 'Релиз');
      await createList(tester, 'В работе');
      await createCard(
        tester,
        title: 'Проверить релиз',
        description: 'Финальный прогон',
      );

      final tileBadgeFinder = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.key.toString().contains('card-checklist-badge-'),
      );
      final dialogProgressFinder = find.byKey(
        const Key('dialog-checklist-progress'),
      );

      // No checklist badge initially.
      expect(tileBadgeFinder, findsNothing);

      // 3. Open EditCardDialog and add 3 items -> 0/3 on dialog & tile.
      await tapText(tester, 'Проверить релиз');
      await pumpUntilFound(tester, textWidget('Редактировать карточку'));

      final addFieldFinder = find.byKey(const Key('checklist-add-field'));
      final addButtonFinder = find.byKey(const Key('checklist-add-button'));
      for (final label in const ['Сборка', 'Тесты', 'Документация']) {
        await tapFinder(tester, addFieldFinder);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(addFieldFinder, label);
        await tester.pump(const Duration(milliseconds: 100));
        await tapFinder(tester, addButtonFinder);
        await pumpUntilFound(tester, textWidget(label));
      }

      await pumpUntilExists(tester, tileBadgeFinder);
      expect(tester.widget<Text>(dialogProgressFinder).data, '0/3');
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('0/3')),
        findsOneWidget,
      );

      // 4. Check 'Сборка' and 'Тесты' -> strikethrough + 2/3 live.
      await tapFinder(tester, find.byType(Checkbox).at(0));
      await pumpUntilExists(
        tester,
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/3')),
      );
      await tapFinder(tester, find.byType(Checkbox).at(1));
      await pumpUntilExists(
        tester,
        find.descendant(of: tileBadgeFinder, matching: textWidget('2/3')),
      );
      expect(tester.widget<Text>(dialogProgressFinder).data, '2/3');
      expect(
        tester.widget<Text>(textWidget('Сборка')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(
        tester.widget<Text>(textWidget('Тесты')).style?.decoration,
        TextDecoration.lineThrough,
      );

      // 5. Check then uncheck 'Документация' -> 3/3 then 2/3 & un-struck.
      await tapFinder(tester, find.byType(Checkbox).at(2));
      await pumpUntilExists(
        tester,
        find.descendant(of: tileBadgeFinder, matching: textWidget('3/3')),
      );
      expect(
        tester.widget<Text>(textWidget('Документация')).style?.decoration,
        TextDecoration.lineThrough,
      );
      await tapFinder(tester, find.byType(Checkbox).at(2));
      await pumpUntilExists(
        tester,
        find.descendant(of: tileBadgeFinder, matching: textWidget('2/3')),
      );
      expect(
        tester.widget<Text>(textWidget('Документация')).style?.decoration,
        isNot(TextDecoration.lineThrough),
      );

      // 6. Edit 'Документация' -> 'Обновить PDF' and delete 'Тесты' -> 1/2.
      await tapFinder(tester, find.byTooltip('Редактировать пункт').at(2));
      final editItemField = find.byKey(const Key('checklist-item-edit-field'));
      await pumpUntilFound(tester, editItemField);
      await tapFinder(tester, editItemField);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(editItemField, 'Обновить PDF');
      await tester.pump(const Duration(milliseconds: 100));
      await tapFinder(tester, find.byTooltip('Сохранить пункт'));
      await pumpUntilFound(tester, textWidget('Обновить PDF'));

      await tapFinder(tester, find.byTooltip('Удалить пункт').at(1));
      await pumpUntilExists(
        tester,
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
      );
      expect(tester.widget<Text>(dialogProgressFinder).data, '1/2');
      expect(textWidget('Тесты'), findsNothing);

      // Close dialog with 'Отмена' — checklist edits were instant-saved.
      await tapText(tester, 'Отмена');
      await tester.pump(const Duration(milliseconds: 300));
      expect(textWidget('Редактировать карточку'), findsNothing);
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
        findsOneWidget,
      );

      // 7. Verify '/boards/today' badge & read-only CardPreviewDialog.
      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(
        tester,
        find.byKey(const ValueKey<String>('today-board-tile')),
      );
      await tapFinder(
        tester,
        find.byKey(const ValueKey<String>('today-board-tile')),
      );
      await pumpUntilFound(tester, find.byType(TodayBoardPage));
      await pumpUntilFound(tester, tileBadgeFinder);
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
        findsOneWidget,
      );

      await tapText(tester, 'Проверить релиз');
      await pumpUntilFound(
        tester,
        find.byKey(const Key('preview-checklist-progress')),
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('preview-checklist-progress')))
            .data,
        '1/2',
      );
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        tester.widget<Text>(textWidget('Сборка')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(
        tester.widget<Text>(textWidget('Обновить PDF')).style?.decoration,
        isNot(TextDecoration.lineThrough),
      );

      await tapText(tester, 'Перейти к доске');
      await pumpUntilFound(tester, find.byType(BoardDetailPage));

      // 8. Copy card to same column (two 1/2 badges) and move one to Архив.
      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Копировать'));
      await tapText(tester, 'Копировать');
      await pumpUntilFound(tester, textWidget('Копировать карточку'));
      await tapText(tester, 'Копировать');
      await tester.pump(const Duration(milliseconds: 500));
      expect(tileBadgeFinder, findsNWidgets(2));
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
        findsNWidgets(2),
      );

      await tapFinder(tester, find.byTooltip('Действия с карточкой').first);
      await pumpUntilFound(tester, textWidget('Переместить'));
      await tapText(tester, 'Переместить');
      await pumpUntilFound(tester, textWidget('Переместить карточку'));
      await tapFinder(tester, find.byKey(const Key('transfer_board_dropdown')));
      await pumpUntilFound(tester, textWidget('Архив').last);
      await tapFinder(tester, textWidget('Архив').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tapText(tester, 'Переместить');
      await tester.pump(const Duration(milliseconds: 500));
      expect(tileBadgeFinder, findsOneWidget);

      // 9. Restart app and verify persisted checklists on both boards.
      await restart(tester);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await pumpUntilFound(tester, textWidget('Релиз'));
      await openBoard(tester, 'Релиз');
      await pumpUntilFound(tester, tileBadgeFinder);
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
        findsOneWidget,
      );
      await tapText(tester, 'Проверить релиз');
      await pumpUntilFound(tester, textWidget('Обновить PDF'));
      expect(
        tester.widget<Text>(textWidget('Сборка')).style?.decoration,
        TextDecoration.lineThrough,
      );
      await tapText(tester, 'Отмена');
      await tester.pump(const Duration(milliseconds: 300));

      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(tester, textWidget('Архив'));
      await openBoard(tester, 'Архив');
      await pumpUntilFound(tester, tileBadgeFinder);
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/2')),
        findsOneWidget,
      );
    }, timeout: const Timeout(Duration(minutes: 3)));

    testWidgets('v1.7.0 E2E: чек-лист при создании карточки, DnD пунктов в '
        'SQLite, ширина диалогов <= 50% и порядок после перезапуска', (
      tester,
    ) async {
      await launch(tester);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await openRegister(tester);
      await submitRegister(
        tester,
        email: 'checklist_dnd@example.com',
        password: _password,
      );
      await pumpUntilFound(
        tester,
        textWidget('У вас пока нет досок'),
        timeout: _authTimeout,
      );

      // Enable Today board.
      await tapFinder(tester, find.byKey(const Key('app_menu_button')));
      await pumpUntilFound(tester, textWidget('Настройки'));
      await tapText(tester, 'Настройки');
      await pumpUntilFound(tester, find.byType(SettingsPage));
      final todaySwitch = find.byKey(const Key('today_board_switch'));
      await pumpUntilFound(tester, todaySwitch);
      await tapFinder(tester, todaySwitch);
      await tester.pump(const Duration(milliseconds: 300));
      await tapFinder(tester, find.byTooltip('Назад'));
      await pumpUntilFound(tester, find.byType(BoardsPage));

      // Create board & 'В работе' column.
      await createBoard(tester, title: 'Релиз 1.7', colorLabel: 'Синий');
      await openBoard(tester, 'Релиз 1.7');
      await createList(tester, 'В работе');

      // 1. CreateCardDialog with immediate checklist, toggle & local DnD.
      await tapText(tester, 'Добавить карточку');
      await pumpUntilFound(tester, textWidget('Новая карточка'));

      final createSurface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(tester.getSize(createSurface).width, lessThanOrEqualTo(640.1));

      await enterLabeled(tester, 'Название', 'Собрать релиз');
      await enterLabeled(tester, 'Описание', 'Детальный чек-лист');

      final addField = find.byKey(const Key('checklist-add-field'));
      final addButton = find.byKey(const Key('checklist-add-button'));
      for (final label in const ['Шаг А', 'Шаг Б', 'Шаг В']) {
        await tapFinder(tester, addField);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(addField, label);
        await tester.pump(const Duration(milliseconds: 100));
        await tapFinder(tester, addButton);
        await pumpUntilFound(tester, textWidget(label));
      }

      await tapFinder(tester, find.byType(Checkbox).at(0));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('dialog-checklist-progress')))
            .data,
        '1/3',
      );
      expect(
        tester.widget<Text>(textWidget('Шаг А')).style?.decoration,
        TextDecoration.lineThrough,
      );

      // Drag 'Шаг В' (index 2) before 'Шаг Б' (slot 1) locally.
      final handles = find.byTooltip('Переместить пункт');
      await tester.ensureVisible(handles.at(2));
      final draftDrag = await tester.startGesture(
        tester.getCenter(handles.at(2)),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await draftDrag.moveTo(
        tester.getCenter(find.byKey(checklistItemSlotKey(1))),
      );
      await tester.pump();
      expect(find.byKey(checklistInsertionIndicatorKey), findsOneWidget);
      await draftDrag.up();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        tester.getTopLeft(textWidget('Шаг В')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг Б')).dy),
      );

      await tapText(tester, 'Создать');
      await pumpUntilFound(tester, textWidget('Собрать релиз'));
      final tileBadgeFinder = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.key.toString().contains('card-checklist-badge-'),
      );
      await pumpUntilExists(tester, tileBadgeFinder);
      expect(
        find.descendant(of: tileBadgeFinder, matching: textWidget('1/3')),
        findsOneWidget,
      );

      // 2. Open EditCardDialog -> verify width <= 50%, saved order, then drag
      // 'Шаг Б' (index 2) before 'Шаг А' (slot 0) to persist in SQLite.
      await tapText(tester, 'Собрать релиз');
      await pumpUntilFound(tester, textWidget('Редактировать карточку'));
      final editSurface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(tester.getSize(editSurface).width, lessThanOrEqualTo(640.1));
      expect(
        tester.getTopLeft(textWidget('Шаг В')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг Б')).dy),
      );

      final editHandles = find.byTooltip('Переместить пункт');
      await tester.ensureVisible(editHandles.at(2));
      final persistDrag = await tester.startGesture(
        tester.getCenter(editHandles.at(2)),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await persistDrag.moveTo(
        tester.getCenter(find.byKey(checklistItemSlotKey(0))),
      );
      await tester.pump();
      expect(find.byKey(checklistInsertionIndicatorKey), findsOneWidget);
      await persistDrag.up();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        tester.getTopLeft(textWidget('Шаг Б')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг А')).dy),
      );
      expect(
        tester.getTopLeft(textWidget('Шаг А')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг В')).dy),
      );

      await tapText(tester, 'Отмена');
      await tester.pump(const Duration(milliseconds: 300));

      // 3. Check /boards/today CardPreviewDialog width <= 50%, order & RO.
      await tapFinder(tester, find.byTooltip('К доскам'));
      await pumpUntilFound(
        tester,
        find.byKey(const ValueKey<String>('today-board-tile')),
      );
      await tapFinder(
        tester,
        find.byKey(const ValueKey<String>('today-board-tile')),
      );
      await pumpUntilFound(tester, find.byType(TodayBoardPage));
      await tapText(tester, 'Собрать релиз');
      await pumpUntilFound(
        tester,
        find.byKey(const Key('preview-checklist-progress')),
      );

      final previewSurface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(tester.getSize(previewSurface).width, lessThanOrEqualTo(640.1));
      expect(find.byIcon(Icons.drag_indicator), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(
        tester.getTopLeft(textWidget('Шаг Б')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг А')).dy),
      );
      expect(
        tester.getTopLeft(textWidget('Шаг А')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг В')).dy),
      );
      await tapText(tester, 'Закрыть');
      await tester.pump(const Duration(milliseconds: 300));

      // 4. Restart app -> verify reordered checklist persisted in SQLite.
      await restart(tester);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await pumpUntilFound(tester, textWidget('Релиз 1.7'));
      await openBoard(tester, 'Релиз 1.7');
      await pumpUntilFound(tester, textWidget('Собрать релиз'));
      await tapText(tester, 'Собрать релиз');
      await pumpUntilFound(tester, textWidget('Шаг Б'));

      expect(
        tester.getTopLeft(textWidget('Шаг Б')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг А')).dy),
      );
      expect(
        tester.getTopLeft(textWidget('Шаг А')).dy,
        lessThan(tester.getTopLeft(textWidget('Шаг В')).dy),
      );
      expect(
        tester.widget<Text>(textWidget('Шаг А')).style?.decoration,
        TextDecoration.lineThrough,
      );
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}

List<File> _backupDbFiles(Directory dir) {
  return dir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.db'))
      .toList();
}

Future<void> launch(WidgetTester tester) async {
  // Registered after the binding's postTest tearDown, so this runs first,
  // while pump() is still allowed. That is the teardown that can unmount.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.binding.setSurfaceSize(null);
    await tester.pump();
    await sl.reset();
    deleteTempDir();
  });
  await tester.binding.setSurfaceSize(const Size(1440, 900));
  await boot(tester);
  await pumpUntilFound(tester, textWidget('Войти'));
}

void deleteTempDir() {
  final dir = _tempDir;
  if (dir != null && dir.existsSync()) {
    dir.deleteSync(recursive: true);
  }
  _tempDir = null;
}

Future<void> restart(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await sl.reset();
  await boot(tester);
}

Future<void> boot(WidgetTester tester) async {
  final prepared = await DatabaseBootstrap().prepare(_dbPath);
  expect(
    prepared.isRight(),
    isTrue,
    reason: 'DatabaseBootstrap.prepare($_dbPath) вернул $prepared',
  );
  final database = AppDatabase(NativeDatabase(File(_dbPath)));
  final reloadController = createAppReloadController();
  configureDependencies(
    database: database,
    dbPath: _dbPath,
    sessionStorage: _session,
    reloadController: reloadController,
  );
  sl<AuthBloc>().add(const AuthEvent.started());
  await sl<BackupService>().runStartupBackupIfEnabled();
  await tester.pumpWidget(
    DesksApp(key: UniqueKey(), reloadController: reloadController),
  );
}

Future<void> openRegister(WidgetTester tester) async {
  await tapText(tester, 'Создать аккаунт');
  await pumpUntilFound(tester, textWidget('Зарегистрироваться'));
  expect(currentRoute(), '/register');
  expect(find.byType(RegisterPage), findsOneWidget);
}

Future<void> submitRegister(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await enterLabeled(tester, 'Email', email);
  await enterLabeled(tester, 'Пароль', password);
  await enterLabeled(tester, 'Повторите пароль', password);
  await tapText(tester, 'Зарегистрироваться');
}

Future<void> submitLogin(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await enterLabeled(tester, 'Email', email);
  await enterLabeled(tester, 'Пароль', password);
  await tapText(tester, 'Войти');
}

Future<void> createBoard(
  WidgetTester tester, {
  required String title,
  String? colorLabel,
}) async {
  await tapText(tester, 'Создайте первую доску');
  await pumpUntilFound(tester, textWidget('Создать доску'));
  if (colorLabel != null) {
    await tapFinder(tester, find.widgetWithText(ChoiceChip, colorLabel));
  }
  await enterLabeled(tester, 'Название', title);
  await tapText(tester, 'Создать');
  await pumpUntilFound(tester, textWidget(title));
  expect(textWidget('Создать доску'), findsNothing);
}

Future<void> createAdditionalBoard(
  WidgetTester tester, {
  required String title,
  String? colorLabel,
}) async {
  await tapFinder(tester, find.byTooltip('Создать доску'));
  await pumpUntilFound(tester, textWidget('Создать доску'));
  if (colorLabel != null) {
    await tapFinder(tester, find.widgetWithText(ChoiceChip, colorLabel));
  }
  await enterLabeled(tester, 'Название', title);
  await tapText(tester, 'Создать');
  await pumpUntilFound(tester, textWidget(title));
  expect(textWidget('Создать доску'), findsNothing);
}

Future<void> createList(WidgetTester tester, String title) async {
  await tapText(tester, 'Добавьте первую колонку');
  await pumpUntilFound(tester, textWidget('Новая колонка'));
  await enterLabeled(tester, 'Название', title);
  await tapText(tester, 'Создать');
  await pumpUntilFound(tester, textWidget(title));
  expect(textWidget('Новая колонка'), findsNothing);
}

Future<void> createCard(
  WidgetTester tester, {
  required String title,
  required String description,
}) async {
  await tapText(tester, 'Добавить карточку');
  await pumpUntilFound(tester, textWidget('Новая карточка'));
  await enterLabeled(tester, 'Название', title);
  await enterLabeled(tester, 'Описание', description);
  await tapText(tester, 'Создать');
  await pumpUntilFound(tester, textWidget(title));
}

Future<void> openBoard(WidgetTester tester, String title) async {
  await tapText(tester, title);
  await pumpUntilFound(tester, boardOpened());
  expect(find.byType(BoardDetailPage), findsOneWidget);
  expect(currentRoute(), matches(_boardPath));
}

// CircularProgressIndicator keeps scheduling frames, so pumpAndSettle never
// finishes. PBKDF2 runs in an isolate; poll real frames until the UI appears.
Future<void> pumpUntilExists(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = _uiTimeout,
  DateTime? deadline,
}) async {
  const step = Duration(milliseconds: 50);
  final limit = deadline ?? DateTime.now().add(timeout);
  while (DateTime.now().isBefore(limit)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail(
    'Не дождались виджета за ${timeout.inSeconds} с: $finder.\n'
    'Маршрут: ${currentRoute()}.\n'
    'Тексты: ${visibleLabels(tester)}',
  );
}

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = _uiTimeout,
}) async {
  final deadline = DateTime.now().add(timeout);
  await pumpUntilExists(tester, finder, timeout: timeout, deadline: deadline);
  await pumpUntilHittable(tester, finder, deadline);
}

Future<void> pumpUntilHittable(
  WidgetTester tester,
  Finder finder,
  DateTime deadline,
) async {
  const step = Duration(milliseconds: 50);
  final hittable = finder.hitTestable();
  while (DateTime.now().isBefore(deadline)) {
    if (hittable.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder.first);
    }
    await tester.pump(step);
  }
  fail(
    'Виджет есть, но на него нельзя нажать: $finder.\n'
    'Маршрут: ${currentRoute()}.\n'
    'Тексты: ${visibleLabels(tester)}',
  );
}

Future<void> tapText(WidgetTester tester, String data) {
  return tapFinder(tester, textWidget(data));
}

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}

Future<void> enterLabeled(
  WidgetTester tester,
  String label,
  String value,
) async {
  final finder = fieldLabeled(label);
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
}

Finder textWidget(String data) {
  return find.byWidgetPredicate((widget) {
    return widget is Text && widget.data == data;
  });
}

/// Empty board offers the first column. A filled board offers a card button.
Finder boardOpened() {
  return find.byWidgetPredicate((widget) {
    if (widget is! Text) {
      return false;
    }
    final data = widget.data;
    return data == 'Добавьте первую колонку' || data == 'Добавить карточку';
  });
}

Finder fieldLabeled(String label) {
  return find.byWidgetPredicate((widget) {
    if (widget is! TextField) {
      return false;
    }
    final decoration = widget.decoration;
    return decoration is InputDecoration && decoration.labelText == label;
  });
}

void expectPainted(Color color) {
  expect(
    find.byWidgetPredicate((widget) {
      return widget is Material && widget.color == color;
    }),
    findsOneWidget,
  );
}

String currentRoute() {
  if (!sl.isRegistered<GoRouter>()) {
    return '<router not registered>';
  }
  return sl<GoRouter>().routerDelegate.currentConfiguration.uri.path;
}

String visibleLabels(WidgetTester tester) {
  final labels = <String>[];
  for (final widget in tester.widgetList<Text>(find.byType(Text))) {
    final data = widget.data;
    if (data == null || data.trim().isEmpty) {
      continue;
    }
    labels.add(data);
    if (labels.length == 40) {
      break;
    }
  }
  return labels.join(' | ');
}

/// In-memory `current_user_id`. Survives [restart] inside one test.
///
/// [failWrites] makes [writeCurrentUserId] throw without changing the id.
final class _FakeSessionStorage implements ISessionStorage {
  String? currentUserId;
  bool failWrites = false;

  @override
  Future<String?> readCurrentUserId() async => currentUserId;

  @override
  Future<void> writeCurrentUserId(String userId) async {
    if (failWrites) {
      throw Exception('keyring write failed');
    }
    currentUserId = userId;
  }

  @override
  Future<void> deleteCurrentUserId() async {
    currentUserId = null;
  }
}
