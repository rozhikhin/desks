import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:trello_clone/app.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/database/database_bootstrap.dart';
import 'package:trello_clone/core/di/injection.dart';
import 'package:trello_clone/features/auth/infrastructure/session_storage.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';
import 'package:trello_clone/features/auth/presentation/pages/login_page.dart';
import 'package:trello_clone/features/auth/presentation/pages/register_page.dart';
import 'package:trello_clone/features/kanban/presentation/pages/board_detail_page.dart';
import 'package:trello_clone/features/kanban/presentation/pages/boards_page.dart';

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
    final dir = Directory.systemTemp.createTempSync('trello_clone_e2e_');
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
  });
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
  configureDependencies(database: database, sessionStorage: _session);
  sl<AuthBloc>().add(const AuthEvent.started());
  await tester.pumpWidget(TrelloApp(key: UniqueKey()));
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
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = _uiTimeout,
}) async {
  const step = Duration(milliseconds: 50);
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) {
      await pumpUntilHittable(tester, finder, deadline);
      return;
    }
  }
  fail(
    'Не дождались виджета за ${timeout.inSeconds} с: $finder.\n'
    'Маршрут: ${currentRoute()}.\n'
    'Тексты: ${visibleLabels(tester)}',
  );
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
