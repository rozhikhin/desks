import 'package:desks/core/database/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';

void main() {
  group('Drift schema snapshot & migration verification', () {
    test('AppDatabase matches drift_schemas/drift_schema_v6.json '
        '(tables and indexes)', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(6);
      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 6);
    });

    test('migrates schema v1 -> v6 creating backup_settings, nullable '
        'color_hex columns, boards.position, user_settings, '
        'card_checklist_items, and working SettingsDao', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final migrated = AppDatabase(connection);
      addTearDown(migrated.close);

      await verifier.migrateAndValidate(migrated, 6);

      final row = await migrated.settingsDao.loadBackupSettings();
      expect(row, isNull);

      await migrated.settingsDao.saveBackupSettings(
        isEnabled: true,
        directoryPath: '/tmp/desks-backups',
        backupOnStartup: true,
        retentionDays: 14,
      );
      final saved = await migrated.settingsDao.loadBackupSettings();
      expect(saved, isNotNull);
      expect(saved!.id, 1);
      expect(saved.isEnabled, isTrue);
      expect(saved.directoryPath, '/tmp/desks-backups');
      expect(saved.backupOnStartup, isTrue);
      expect(saved.retentionDays, 14);
    });

    test('migrates populated v1 database to v6 backfilling board positions per '
        'owner without losing any kanban data', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(1);
      schema.rawDatabase
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 100)",
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u2', 'other@example.com', 'hash', 101)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b1', 'u1', 'Старая', '#0079BF', 100)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b3', 'u1', 'Новая Б', '#519839', 200)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b2', 'u1', 'Новая А', '#D29034', 200)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-other', 'u2', 'Чужая', '#89609E', 500)",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l1', 'b1', 'Сделать', 1024.0)",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, created_at) '
          "VALUES ('c1', 'l1', 'Задача', 'Описание', 1024.0, 300)",
        );

      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 6);

      final u1Boards = await database
          .customSelect(
            'SELECT id, position FROM boards '
            "WHERE owner_id = 'u1' ORDER BY position ASC, id ASC",
          )
          .get();
      expect(
        [for (final row in u1Boards) row.read<String>('id')],
        ['b2', 'b3', 'b1'],
      );
      expect(
        [for (final row in u1Boards) row.read<double>('position')],
        [1024.0, 2048.0, 3072.0],
      );

      final u2Board = await database
          .customSelect("SELECT position FROM boards WHERE id = 'b-other'")
          .getSingle();
      expect(u2Board.read<double>('position'), 1024.0);

      final lists = await database
          .customSelect('SELECT * FROM board_lists')
          .get();
      final cards = await database.customSelect('SELECT * FROM cards').get();
      expect(lists, hasLength(1));
      expect(lists.single.readNullable<String>('color_hex'), isNull);
      expect(cards, hasLength(1));
      expect(cards.single.read<String>('description'), 'Описание');
      expect(cards.single.readNullable<String>('color_hex'), isNull);
    });

    test('migrates populated v2 database to v6 preserving backup_settings and '
        'backfilling boards.position', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(2);
      schema.rawDatabase
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 100)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b1', 'u1', 'Первая', '#0079BF', 100)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b2', 'u1', 'Вторая', '#519839', 200)",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l1', 'b1', 'Сделать', 1024.0)",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, created_at) '
          "VALUES ('c1', 'l1', 'Задача', 'Описание', 1024.0, 300)",
        )
        ..execute(
          'INSERT INTO backup_settings '
          '(id, is_enabled, directory_path, backup_on_startup, '
          'retention_days) '
          "VALUES (1, 1, '/tmp/backups', 1, 45)",
        );

      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 6);

      final boards = await database
          .customSelect(
            'SELECT id, position FROM boards ORDER BY position ASC, id ASC',
          )
          .get();
      expect([for (final r in boards) r.read<String>('id')], ['b2', 'b1']);
      expect(
        [for (final r in boards) r.read<double>('position')],
        [1024.0, 2048.0],
      );

      final settings = await database.settingsDao.loadBackupSettings();
      expect(settings?.isEnabled, isTrue);
      expect(settings?.directoryPath, '/tmp/backups');
      expect(settings?.backupOnStartup, isTrue);
      expect(settings?.retentionDays, 45);
    });

    test('migrates populated v3 database to v6 preserving colors and '
        'backfilling boards.position in '
        'created_at DESC, id ASC order', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(3);
      schema.rawDatabase
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 100)",
        )
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u2', 'second@example.com', 'hash', 101)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-old', 'u1', 'Старая', '#0079BF', 100)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-tie-b', 'u1', 'Тай Б', '#D29034', 300)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-tie-a', 'u1', 'Тай А', '#519839', 300)",
        )
        ..execute(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-u2', 'u2', 'Доска 2', '#B04632', 400)",
        )
        ..execute(
          'INSERT INTO board_lists (id, board_id, title, position, color_hex) '
          "VALUES ('l1', 'b-old', 'Сделать', 1024.0, '#D29034')",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, color_hex, created_at) '
          "VALUES ('c1', 'l1', 'Задача', 'Описание', 1024.0, '#B04632', 300)",
        );

      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 6);

      final u1Boards = await database
          .customSelect(
            'SELECT id, position FROM boards '
            "WHERE owner_id = 'u1' ORDER BY position ASC, id ASC",
          )
          .get();
      expect(
        [for (final r in u1Boards) r.read<String>('id')],
        ['b-tie-a', 'b-tie-b', 'b-old'],
      );
      expect(
        [for (final r in u1Boards) r.read<double>('position')],
        [1024.0, 2048.0, 3072.0],
      );

      final u2Boards = await database
          .customSelect("SELECT position FROM boards WHERE owner_id = 'u2'")
          .getSingle();
      expect(u2Boards.read<double>('position'), 1024.0);

      final indexes = await database
          .customSelect(
            "SELECT name, sql FROM sqlite_master WHERE type = 'index'",
          )
          .get();
      final indexSqlByName = {
        for (final r in indexes)
          r.read<String>('name'): r.readNullable<String>('sql') ?? '',
      };
      expect(indexSqlByName.keys, contains('idx_boards_owner_pos'));
      expect(indexSqlByName.keys, isNot(contains('idx_boards_owner_created')));
      final migratedIndexSql = indexSqlByName['idx_boards_owner_pos']!
          .toUpperCase();
      expect(migratedIndexSql, contains('OWNER_ID'));
      expect(migratedIndexSql, contains('POSITION'));
      expect(migratedIndexSql, contains('ID'));

      final updatedList = await database
          .customSelect("SELECT color_hex FROM board_lists WHERE id = 'l1'")
          .getSingle();
      final updatedCard = await database
          .customSelect("SELECT color_hex FROM cards WHERE id = 'c1'")
          .getSingle();
      expect(updatedList.readNullable<String>('color_hex'), '#D29034');
      expect(updatedCard.readNullable<String>('color_hex'), '#B04632');
    });

    test('migrates populated v4 database to v6 creating user_settings and '
        'card_checklist_items without losing existing data', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase
        ..execute('PRAGMA foreign_keys = ON;')
        ..execute(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 100)",
        )
        ..execute(
          'INSERT INTO boards '
          '(id, owner_id, title, color_hex, position, created_at) '
          "VALUES ('b1', 'u1', 'Работа', '#0079BF', 1024.0, 200)",
        )
        ..execute(
          'INSERT INTO board_lists '
          '(id, board_id, title, position, color_hex) '
          "VALUES ('l1', 'b1', 'В работе', 1024.0, '#D29034')",
        )
        ..execute(
          'INSERT INTO cards '
          '(id, list_id, title, description, position, color_hex, '
          'created_at) '
          "VALUES ('c1', 'l1', 'Отчёт', 'Текст', 1024.0, '#B04632', 300)",
        )
        ..execute(
          'INSERT INTO backup_settings '
          '(id, is_enabled, directory_path, backup_on_startup, '
          'retention_days) '
          "VALUES (1, 1, '/tmp/backups', 1, 21)",
        );

      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 6);

      expect(await database.settingsDao.loadUserSettings('u1'), isNull);
      await database.settingsDao.saveShowTodayBoard(
        userId: 'u1',
        showTodayBoard: true,
      );
      final savedPrefs = await database.settingsDao.loadUserSettings('u1');
      expect(savedPrefs?.showTodayBoard, isTrue);

      final boards = await database.kanbanDao.findBoardsByOwner('u1');
      expect(boards.single.title, 'Работа');
      expect(boards.single.position, 1024.0);
      final backup = await database.settingsDao.loadBackupSettings();
      expect(backup?.retentionDays, 21);
    });

    test(
      'migrates populated v5 database to v6 creating card_checklist_items '
      'and idx_checklist_items_card_pos without losing existing data',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final schema = await verifier.schemaAt(5);
        schema.rawDatabase
          ..execute('PRAGMA foreign_keys = ON;')
          ..execute(
            'INSERT INTO users (id, email, password_hash, created_at) '
            "VALUES ('u1', 'user@example.com', 'hash', 100)",
          )
          ..execute(
            'INSERT INTO boards '
            '(id, owner_id, title, color_hex, position, created_at) '
            "VALUES ('b1', 'u1', 'Работа', '#0079BF', 1024.0, 200)",
          )
          ..execute(
            'INSERT INTO board_lists '
            '(id, board_id, title, position, color_hex) '
            "VALUES ('l1', 'b1', 'В работе', 1024.0, '#D29034')",
          )
          ..execute(
            'INSERT INTO cards '
            '(id, list_id, title, description, position, color_hex, '
            'created_at) '
            "VALUES ('c1', 'l1', 'Отчёт', 'Текст', 1024.0, '#B04632', 300)",
          )
          ..execute(
            'INSERT INTO user_settings (user_id, show_today_board) '
            "VALUES ('u1', 1)",
          );

        final database = AppDatabase(schema.newConnection());
        addTearDown(database.close);

        await verifier.migrateAndValidate(database, 6);

        final prefs = await database.settingsDao.loadUserSettings('u1');
        expect(prefs?.showTodayBoard, isTrue);
        final cards = await database.kanbanDao.findCardsByBoard('b1');
        expect(cards.single.title, 'Отчёт');
        expect(
          await database.kanbanDao.findChecklistItemsByCard('c1'),
          isEmpty,
        );

        await database.customStatement(
          'INSERT INTO card_checklist_items '
          '(id, card_id, title, is_completed, position) '
          "VALUES ('i1', 'c1', 'Первый пункт', 1, 1024.0)",
        );
        final items = await database.kanbanDao.findChecklistItemsByCard('c1');
        expect(items, hasLength(1));
        expect(items.single.title, 'Первый пункт');
        expect(items.single.isCompleted, isTrue);
      },
    );

    test(
      'validateDatabaseSchema confirms runtime schema matches AppDatabase',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final connection = await verifier.startAt(6);
        final database = AppDatabase(connection);
        addTearDown(database.close);

        await database.validateDatabaseSchema();
      },
    );
  });
}
