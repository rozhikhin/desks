import 'dart:io';
import 'dart:ui' as ui;

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/infrastructure/session_storage.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/backup_result.dart';
import 'package:desks/features/settings/domain/i_backup_executor.dart';
import 'package:desks/features/settings/domain/i_backup_restorer.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';

const _outputDir = 'docs/screenshots/linux-deb';

final class _DemoBackupExecutor implements IBackupExecutor {
  @override
  Future<Either<BackupFailure, BackupResult>> executeBackup({
    required BackupDirectoryPath directoryPath,
    required RetentionDays retentionDays,
  }) async {
    return Right(
      BackupResult(
        backupFilePath:
            '${directoryPath.getOrCrash()}/desks-backup-20261212T213000Z.db',
        createdAtUtc: DateTime.utc(2026, 12, 12, 21, 30),
        deletedExpiredCount: 2,
      ),
    );
  }
}

final class _DemoBackupRestorer implements IBackupRestorer {
  @override
  Future<Either<BackupFailure, RestoreResult>> restoreBackup({
    required BackupFilePath backupFilePath,
  }) async {
    return Right(
      RestoreResult(
        sourceFilePath: backupFilePath.getOrCrash(),
        restoredSchemaVersion: AppDatabase.latestSchemaVersion,
        migrated: false,
      ),
    );
  }
}

final class _DemoBackupFilePicker implements IBackupFilePicker {
  @override
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  }) async {
    return const Right(
      '/home/alex/Backups/desks/desks-backup-20261212T213000Z.db',
    );
  }
}

final class _InMemorySessionStorage implements ISessionStorage {
  String? _userId;

  @override
  Future<String?> readCurrentUserId() async => _userId;

  @override
  Future<void> writeCurrentUserId(String userId) async {
    _userId = userId;
  }

  @override
  Future<void> deleteCurrentUserId() async {
    _userId = null;
  }
}

Future<void> _loadRealFonts() async {
  final golosLoader = FontLoader('GolosText');
  const golosFontPaths = <String>[
    'assets/fonts/GolosText-Regular.ttf',
    'assets/fonts/GolosText-Medium.ttf',
    'assets/fonts/GolosText-SemiBold.ttf',
    'assets/fonts/GolosText-Bold.ttf',
  ];
  for (final fontPath in golosFontPaths) {
    final file = File(fontPath);
    if (!file.existsSync()) {
      throw StateError('Missing bundled font asset: $fontPath');
    }
    final bytes = await file.readAsBytes();
    golosLoader.addFont(
      Future<ByteData>.syncValue(ByteData.sublistView(bytes)),
    );
  }
  await golosLoader.load();

  final robotoLoader = FontLoader('Roboto');
  final textFontPaths = <String>[
    '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSans-Medium.ttf',
    '/usr/share/fonts/truetype/noto/NotoSans-SemiBold.ttf',
    '/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf',
  ];
  var loadedText = 0;
  for (final fontPath in textFontPaths) {
    final file = File(fontPath);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      robotoLoader.addFont(
        Future<ByteData>.syncValue(ByteData.sublistView(bytes)),
      );
      loadedText++;
    }
  }
  if (loadedText == 0) {
    final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (fallback.existsSync()) {
      final bytes = await fallback.readAsBytes();
      robotoLoader.addFont(
        Future<ByteData>.syncValue(ByteData.sublistView(bytes)),
      );
    }
  }
  await robotoLoader.load();

  const releaseIconsPath =
      'build/linux/x64/release/bundle/data/flutter_assets/fonts/'
      'MaterialIcons-Regular.otf';
  final iconPaths = <String>[
    'build/flutter_assets/fonts/MaterialIcons-Regular.otf',
    releaseIconsPath,
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final iconPath in iconPaths) {
    final file = File(iconPath);
    if (file.existsSync()) {
      final iconLoader = FontLoader('MaterialIcons');
      final bytes = await file.readAsBytes();
      iconLoader.addFont(
        Future<ByteData>.syncValue(ByteData.sublistView(bytes)),
      );
      await iconLoader.load();
      break;
    }
  }
}

Future<void> _setSurface(
  WidgetTester tester, {
  required double width,
  required double height,
  double pixelRatio = 2.0,
}) async {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = Size(width * pixelRatio, height * pixelRatio);
  await tester.pump();
}

Future<void> _settleFrames(WidgetTester tester, [int count = 6]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String filename,
) async {
  await _settleFrames(tester, 8);
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_outputDir);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final outFile = File('$_outputDir/$filename');
    await outFile.writeAsBytes(byteData!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture Desks Linux desktop documentation screenshots', (
    tester,
  ) async {
    WidgetsApp.debugAllowBannerOverride = false;
    await tester.runAsync(_loadRealFonts);
    addTearDown(() {
      WidgetsApp.debugAllowBannerOverride = true;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final database = AppDatabase(NativeDatabase.memory());
    final sessionStorage = _InMemorySessionStorage();
    configureDependencies(
      database: database,
      sessionStorage: sessionStorage,
      backupExecutor: _DemoBackupExecutor(),
      backupRestorer: _DemoBackupRestorer(),
      backupFilePicker: _DemoBackupFilePicker(),
    );
    addTearDown(() async {
      await sl.reset();
    });

    final boundaryKey = GlobalKey();
    await _setSurface(tester, width: 960, height: 600);
    await tester.pumpWidget(
      RepaintBoundary(key: boundaryKey, child: const DesksApp()),
    );
    sl<AuthBloc>().add(const AuthEvent.started());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await _settleFrames(tester);

    // 1. Login screen (/login)
    expect(find.text('Войти'), findsOneWidget);
    await _capture(tester, boundaryKey, '01-login.png');

    // 2. Register screen (/register)
    await tester.tap(find.text('Создать аккаунт'));
    await _settleFrames(tester);
    expect(find.text('Зарегистрироваться'), findsOneWidget);
    await _capture(tester, boundaryKey, '02-register.png');

    // Register a realistic user via AuthService (in real runAsync for Isolate)
    final registered = await tester.runAsync(() async {
      final result = await sl<AuthService>().register(
        email: 'alex@example.com',
        password: 'DemoPassword123',
        confirmPassword: 'DemoPassword123',
      );
      return result.getOrElse((l) => throw StateError('Register failed: $l'));
    });
    final user = registered!;
    await _settleFrames(tester, 10);

    // 3. Empty boards screen (/boards)
    expect(find.text('У вас пока нет досок'), findsOneWidget);
    await _capture(tester, boundaryKey, '03-boards-empty.png');

    // 4. Create board dialog with full 8-color palette
    await tester.tap(find.text('Создайте первую доску'));
    await _settleFrames(tester);
    await tester.enterText(find.byType(TextField).first, 'Релиз v1.7');
    await _settleFrames(tester);
    expect(find.text('Создать доску'), findsOneWidget);
    await _capture(tester, boundaryKey, '04-create-board-dialog.png');

    // Close dialog without submitting, then seed 5 boards with staggered times
    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    final boardsService = sl<BoardsService>();
    Future<void> pause() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    final b5 = (await boardsService.createBoard(
      ownerId: user.id,
      title: 'Поездка летом',
      colorHex: '#00AECC',
    )).getOrElse((l) => throw StateError('$l'));
    await pause();
    final b4 = (await boardsService.createBoard(
      ownerId: user.id,
      title: 'Книги и обучение',
      colorHex: '#89609E',
    )).getOrElse((l) => throw StateError('$l'));
    await pause();
    final b3 = (await boardsService.createBoard(
      ownerId: user.id,
      title: 'Домашние дела',
      colorHex: '#D29034',
    )).getOrElse((l) => throw StateError('$l'));
    await pause();
    final b2 = (await boardsService.createBoard(
      ownerId: user.id,
      title: 'Личные проекты',
      colorHex: '#519839',
    )).getOrElse((l) => throw StateError('$l'));
    await pause();
    final b1 = (await boardsService.createBoard(
      ownerId: user.id,
      title: 'Релиз v1.7',
      colorHex: '#0079BF',
    )).getOrElse((l) => throw StateError('$l'));
    await pause();
    final primaryBoard = b1;
    final emptyBoard = b2;
    expect([b3, b4, b5], hasLength(3));

    // 5. Populated boards grid (/boards)
    await _setSurface(tester, width: 1120, height: 640);
    await _settleFrames(tester, 10);
    expect(find.text('Релиз v1.7'), findsOneWidget);
    await _capture(tester, boundaryKey, '05-boards-grid.png');

    // 6. Empty board (/boards/:boardId)
    await _setSurface(tester, width: 960, height: 600);
    sl<GoRouter>().go('/boards/${emptyBoard.id.getOrCrash()}');
    await _settleFrames(tester, 10);
    expect(find.text('На доске пока нет колонок'), findsOneWidget);
    await _capture(tester, boundaryKey, '06-board-empty.png');

    // Seed a column on another board for cross-board card transfer dialog.
    final detailService = sl<BoardDetailService>();
    (await detailService.createList(
      ownerId: user.id,
      boardId: b3.id,
      title: 'Покупки',
    )).getOrElse((l) => throw StateError('$l'));
    final listTodo = (await detailService.createList(
      ownerId: user.id,
      boardId: primaryBoard.id,
      title: 'Запланировано',
    )).getOrElse((l) => throw StateError('$l'));
    final listInProgress = (await detailService.createList(
      ownerId: user.id,
      boardId: primaryBoard.id,
      title: 'В работе',
    )).getOrElse((l) => throw StateError('$l'));
    final listDone = (await detailService.createList(
      ownerId: user.id,
      boardId: primaryBoard.id,
      title: 'Готово',
    )).getOrElse((l) => throw StateError('$l'));

    await detailService.updateListColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listInProgress.id,
      colorHex: '#D29034',
    );
    await detailService.updateListColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listDone.id,
      colorHex: '#519839',
    );

    final c1 = (await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listTodo.id,
      title: 'Добавить экран настроек',
      description:
          'Вынести каталог резервных копий и параметры расписания '
          'в отдельный экран приложения.',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      cardId: c1.id,
      colorHex: '#0079BF',
    );
    final c2 = (await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listTodo.id,
      title: 'Проверить миграцию схемы БД',
      description:
          'Убедиться, что резервная копия pre-migration создаётся и '
          'проверяется до запуска onUpgrade.',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      cardId: c2.id,
      colorHex: '#B04632',
    );
    await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listTodo.id,
      title: 'Обновить иконку в меню Ubuntu',
      description: '',
    );

    final c4 = (await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listInProgress.id,
      title: 'Подготовить руководство пользователя',
      description:
          'Описать установку и обновление .deb-пакета, основные сценарии '
          'работы с досками, колонками и карточками.\n'
          'Добавить актуальные скриншоты всех экранов и диалогов.',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      cardId: c4.id,
      colorHex: '#89609E',
    );
    Future<void> seedChecklistItem(
      UniqueId boardId,
      UniqueId cardId,
      String title, {
      bool isCompleted = false,
    }) async {
      final item = (await detailService.addChecklistItem(
        ownerId: user.id,
        boardId: boardId,
        cardId: cardId,
        title: title,
      )).getOrElse((l) => throw StateError('$l'));
      if (isCompleted) {
        (await detailService.toggleChecklistItem(
          ownerId: user.id,
          boardId: boardId,
          cardId: cardId,
          itemId: item.id,
          isCompleted: true,
        )).getOrElse((l) => throw StateError('$l'));
      }
    }

    await seedChecklistItem(
      primaryBoard.id,
      c4.id,
      'Описать установку .deb-пакета',
      isCompleted: true,
    );
    await seedChecklistItem(
      primaryBoard.id,
      c4.id,
      'Обновить раздел про чек-листы',
      isCompleted: true,
    );
    await seedChecklistItem(
      primaryBoard.id,
      c4.id,
      'Перегенерировать 26 скриншотов',
    );
    await seedChecklistItem(
      primaryBoard.id,
      c4.id,
      'Собрать PDF-версии руководств',
    );
    await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listInProgress.id,
      title: 'Собрать PDF-версии руководств',
      description:
          'Настроить автоматическую генерацию PDF из Markdown с '
          'оглавлением, таблицами и скриншотами.',
    );

    final c6 = (await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listDone.id,
      title: 'Собрать пакет desks_1.7.0_amd64.deb',
      description:
          'Проверить установку через apt, ярлык в меню приложений и '
          'контрольную сумму .sha256.',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: primaryBoard.id,
      cardId: c6.id,
      colorHex: '#4BBF6B',
    );
    await seedChecklistItem(
      primaryBoard.id,
      c6.id,
      'Собрать релизный бандл Flutter',
      isCompleted: true,
    );
    await seedChecklistItem(
      primaryBoard.id,
      c6.id,
      'Проверить установку через apt',
      isCompleted: true,
    );
    await seedChecklistItem(
      primaryBoard.id,
      c6.id,
      'Рассчитать контрольную сумму .sha256',
      isCompleted: true,
    );
    await detailService.createCard(
      ownerId: user.id,
      boardId: primaryBoard.id,
      listId: listDone.id,
      title: 'Проверить автологин GNOME Keyring',
      description: '',
    );
    await _settleFrames(tester);

    // 7. Full Kanban board (/boards/:boardId)
    await _setSurface(tester, width: 1180, height: 680);
    sl<GoRouter>().go('/boards/${primaryBoard.id.getOrCrash()}');
    await _settleFrames(tester, 10);
    expect(find.text('Запланировано'), findsOneWidget);
    expect(find.text('В работе'), findsOneWidget);
    expect(find.text('Готово'), findsOneWidget);
    await _capture(tester, boundaryKey, '07-board-kanban.png');

    // 8. Create card dialog (with immediate checklist creation)
    await _setSurface(tester, width: 1180, height: 740);
    await tester.tap(find.text('Добавить карточку').first);
    await _settleFrames(tester);
    final createFields = find.byType(TextField);
    await tester.enterText(createFields.at(0), 'Настроить автобэкап базы');
    await tester.enterText(
      createFields.at(1),
      'Сохранять резервную копию app.db при запуске приложения.\n'
      'Хранить последние 5 копий в выбранной папке.',
    );
    await _settleFrames(tester);
    for (final draftItem in <String>[
      'Выбрать каталог резервных копий',
      'Включить автобэкап при запуске',
      'Проверить восстановление из копии',
    ]) {
      await tester.enterText(
        find.byKey(const Key('checklist-add-field')),
        draftItem,
      );
      await tester.tap(find.byKey(const Key('checklist-add-button')));
      await _settleFrames(tester);
    }
    await tester.tap(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Checkbox))
          .first,
    );
    await _settleFrames(tester);
    expect(find.text('Новая карточка'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    await _capture(tester, boundaryKey, '08-create-card-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 9. Edit card dialog
    await _setSurface(tester, width: 1180, height: 780);
    await tester.tap(find.text('Подготовить руководство пользователя'));
    await _settleFrames(tester);
    expect(find.text('Редактировать карточку'), findsOneWidget);
    expect(find.byKey(const Key('dialog-checklist-progress')), findsOneWidget);
    await _capture(tester, boundaryKey, '09-edit-card-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _setSurface(tester, width: 1180, height: 680);
    await _settleFrames(tester);

    // 10. Delete confirmation dialog (column delete)
    await tester.tap(find.byTooltip('Действия с колонкой').last);
    await _settleFrames(tester);
    await tester.tap(find.text('Удалить'));
    await _settleFrames(tester);
    expect(find.text('Удалить колонку?'), findsOneWidget);
    await _capture(tester, boundaryKey, '10-delete-confirm-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 10b. Board actions menu in AppBar
    await tester.tap(find.byKey(const Key('board_menu_button')));
    await _settleFrames(tester, 8);
    expect(find.text('Переименовать'), findsOneWidget);
    expect(find.text('Изменить цвет'), findsOneWidget);
    expect(find.text('Удалить'), findsOneWidget);
    await _capture(tester, boundaryKey, '18-board-menu.png');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settleFrames(tester);

    // 10c. Card color picker dialog
    await tester.tap(find.byTooltip('Действия с карточкой').first);
    await _settleFrames(tester, 8);
    await tester.tap(find.text('Изменить цвет'));
    await _settleFrames(tester, 8);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Оранжевый'));
    await _settleFrames(tester);
    expect(find.text('Цвет карточки'), findsOneWidget);
    expect(find.text('Без цвета'), findsOneWidget);
    await _capture(tester, boundaryKey, '19-card-color-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 10d. Card context menu (5 actions)
    await tester.tap(find.byTooltip('Действия с карточкой').first);
    await _settleFrames(tester, 8);
    expect(find.text('Переместить'), findsOneWidget);
    expect(find.text('Копировать'), findsOneWidget);
    await _capture(tester, boundaryKey, '20-card-menu.png');

    // 10e. Move card to another board dialog
    await tester.tap(find.text('Переместить'));
    await _settleFrames(tester, 8);
    expect(find.text('Переместить карточку'), findsOneWidget);
    await tester.tap(find.byKey(const Key('transfer_board_dropdown')));
    await _settleFrames(tester, 8);
    await tester.tap(find.text('Домашние дела').last);
    await _settleFrames(tester, 8);
    await _capture(tester, boundaryKey, '21-move-card-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 10f. Copy card dialog (same board/column preselected)
    await tester.tap(find.byTooltip('Действия с карточкой').first);
    await _settleFrames(tester, 8);
    await tester.tap(find.text('Копировать'));
    await _settleFrames(tester, 8);
    expect(find.text('Копировать карточку'), findsOneWidget);
    await _capture(tester, boundaryKey, '22-copy-card-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 11. Application menu open on /boards
    await _setSurface(tester, width: 1120, height: 640);
    sl<GoRouter>().go('/boards');
    await _settleFrames(tester, 10);
    await tester.tap(find.byKey(const Key('app_menu_button')));
    await _settleFrames(tester, 8);
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Документация'), findsOneWidget);
    expect(find.text('О программе'), findsOneWidget);
    await _capture(tester, boundaryKey, '12-app-menu.png');

    // 12. About dialog
    await tester.tap(find.text('О программе'));
    await _settleFrames(tester, 8);
    expect(find.text('О программе'), findsOneWidget);
    await _capture(tester, boundaryKey, '13-about-dialog.png');

    await tester.tap(find.text('Закрыть'));
    await _settleFrames(tester);

    // 13. Settings screen — backup and Today disabled by default
    await _setSurface(tester, width: 960, height: 780);
    sl<GoRouter>().go('/settings');
    await _settleFrames(tester, 10);
    expect(find.text('Резервное копирование'), findsOneWidget);
    expect(find.text('Формировать список Сегодня'), findsOneWidget);
    await _capture(tester, boundaryKey, '14-settings-backup-disabled.png');

    // 13b. Settings screen — Today enabled independently with backup disabled
    await tester.tap(find.byKey(const Key('today_board_switch')));
    await _settleFrames(tester);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('today_board_switch')))
          .value,
      isTrue,
    );
    await _capture(tester, boundaryKey, '23-settings-today.png');

    // 14. Settings screen — backup enabled, configured, saved & manual backup
    final backupCheckbox = find.byKey(const Key('backup_enabled_checkbox'));
    await tester.ensureVisible(backupCheckbox);
    await tester.tap(backupCheckbox);
    await _settleFrames(tester, 4);
    final dirField = find.byKey(const Key('backup_directory_field'));
    await tester.ensureVisible(dirField);
    await tester.enterText(dirField, '/home/alex/Backups/desks');
    final startupCheckbox = find.byKey(const Key('backup_on_startup_checkbox'));
    await tester.ensureVisible(startupCheckbox);
    await tester.tap(startupCheckbox);
    await _settleFrames(tester, 4);
    final saveBtn = find.byKey(const Key('backup_save_button'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await _settleFrames(tester, 8);
    expect(find.text('Настройки сохранены'), findsOneWidget);
    final runBtn = find.byKey(const Key('backup_run_now_button'));
    await tester.ensureVisible(runBtn);
    await tester.tap(runBtn);
    await _settleFrames(tester, 10);
    expect(find.textContaining('Резервная копия создана:'), findsOneWidget);
    await _capture(tester, boundaryKey, '15-settings-backup-enabled.png');

    // 15. Settings screen — restore from backup section
    await tester.ensureVisible(find.byKey(const Key('restore_run_button')));
    await tester.tap(find.byKey(const Key('restore_pick_file_button')));
    await _settleFrames(tester);
    expect(
      find.text('/home/alex/Backups/desks/desks-backup-20261212T213000Z.db'),
      findsOneWidget,
    );
    await _capture(tester, boundaryKey, '16-settings-restore.png');

    // 16. Restore confirmation dialog
    await tester.tap(find.byKey(const Key('restore_run_button')));
    await _settleFrames(tester, 8);
    expect(find.text('Восстановить базу данных?'), findsOneWidget);
    await _capture(tester, boundaryKey, '17-restore-confirm-dialog.png');

    await tester.tap(find.text('Отмена'));
    await _settleFrames(tester);

    // 16b. Seed «В работе» on 2 more boards so Today shows 3 board columns
    final b3InProgress = (await detailService.createList(
      ownerId: user.id,
      boardId: b3.id,
      title: 'В работе',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.createCard(
      ownerId: user.id,
      boardId: b3.id,
      listId: b3InProgress.id,
      title: 'Заказать фильтр для воды',
      description:
          'Проверить размер картриджа и заказать комплект с доставкой.',
    );
    final mailCard = (await detailService.createCard(
      ownerId: user.id,
      boardId: b3.id,
      listId: b3InProgress.id,
      title: 'Разобрать почту',
      description: '',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: b3.id,
      cardId: mailCard.id,
      colorHex: '#0079BF',
    );

    final b4InProgress = (await detailService.createList(
      ownerId: user.id,
      boardId: b4.id,
      title: 'в работе',
    )).getOrElse((l) => throw StateError('$l'));
    final dddCard = (await detailService.createCard(
      ownerId: user.id,
      boardId: b4.id,
      listId: b4InProgress.id,
      title: 'Дочитать главу про DDD',
      description: 'Выписать заметки по доменным событиям и репозиториям.',
    )).getOrElse((l) => throw StateError('$l'));
    await detailService.updateCardColor(
      ownerId: user.id,
      boardId: b4.id,
      cardId: dddCard.id,
      colorHex: '#519839',
    );
    await seedChecklistItem(
      b4.id,
      dddCard.id,
      'Прочитать главу о репозиториях',
      isCompleted: true,
    );
    await seedChecklistItem(b4.id, dddCard.id, 'Выписать примеры агрегатов');
    await _settleFrames(tester);

    // 16c. Boards screen with red «Сегодня» tile first
    await _setSurface(tester, width: 1120, height: 640);
    sl<GoRouter>().go('/boards');
    await _settleFrames(tester, 10);
    expect(
      find.byKey(const ValueKey<String>('today-board-tile')),
      findsOneWidget,
    );
    expect(find.text('Релиз v1.7'), findsOneWidget);
    await _capture(tester, boundaryKey, '24-boards-with-today.png');

    // 16d. Virtual «Сегодня» board screen (/boards/today)
    await _setSurface(tester, width: 1180, height: 680);
    sl<GoRouter>().go('/boards/today');
    await _settleFrames(tester, 10);
    expect(find.text('Сегодня'), findsOneWidget);
    expect(find.text('Релиз v1.7'), findsOneWidget);
    expect(find.text('Домашние дела'), findsOneWidget);
    expect(find.text('Книги и обучение'), findsOneWidget);
    expect(find.byTooltip('Действия с карточкой'), findsNothing);
    await _capture(tester, boundaryKey, '25-today-board.png');

    // 16e. Read-only CardPreviewDialog with checklist on /boards/today
    await tester.tap(find.text('Подготовить руководство пользователя'));
    await _settleFrames(tester, 8);
    expect(find.byKey(const Key('preview-checklist-progress')), findsOneWidget);
    await _capture(tester, boundaryKey, '26-today-card-preview-dialog.png');
    await tester.tap(find.text('Закрыть'));
    await _settleFrames(tester);

    // 17. Database fatal error diagnostic screen
    await _setSurface(tester, width: 960, height: 340);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: const DatabaseFatalErrorApp(
          failure: DatabaseBootstrapFailure.openFailed(
            dbPath: '/home/user/.local/share/ru.itwk.desks/app.db',
            message: 'SQLITE_BUSY',
          ),
          dbPath: '/home/user/.local/share/ru.itwk.desks/app.db',
          logPath: '/home/user/.local/state/ru.itwk.desks/desks.log',
        ),
      ),
    );
    await _settleFrames(tester, 8);
    expect(
      find.text('Не удалось открыть данные. Файл базы не изменён.'),
      findsOneWidget,
    );
    await _capture(tester, boundaryKey, '11-database-error.png');
  });
}
