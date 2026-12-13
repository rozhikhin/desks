import 'dart:io';

import 'package:desks/core/database/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/project.md — Надёжность данных', () {
    test('schemaVersion == AppDatabase.latestSchemaVersion, '
        'PRAGMA foreign_keys = ON и PRAGMA busy_timeout = 5000', () async {
      final database = _memory();

      expect(database.schemaVersion, AppDatabase.latestSchemaVersion);
      expect(database.schemaVersion, 6);

      final userVersion = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(userVersion.data.values.single, 6);

      final foreignKeys = await database
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      expect(foreignKeys.data.values.single, 1);

      final busyTimeout = await database
          .customSelect('PRAGMA busy_timeout')
          .getSingle();
      expect(busyTimeout.data.values.single, 5000);

      await expectLater(
        database.customStatement(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b-missing', 'missing-user', 'Доска', '#1565C0', 1)",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test(
      'индексы idx_boards_owner_pos (owner_id, position, id), '
      'idx_lists_board_pos и idx_cards_list_pos есть в sqlite_master',
      () async {
        final database = _memory();
        final rows = await database
            .customSelect(
              'SELECT name, sql FROM sqlite_master '
              "WHERE type = 'index' AND name NOT LIKE 'sqlite_%'",
            )
            .get();
        final byName = <String, String>{
          for (final row in rows)
            row.read<String>('name'): row.read<String>('sql'),
        };

        expect(
          byName.keys,
          containsAll(<String>[
            'idx_boards_owner_pos',
            'idx_lists_board_pos',
            'idx_cards_list_pos',
            'idx_checklist_items_card_pos',
          ]),
        );
        expect(byName.keys, isNot(contains('idx_boards_owner_created')));
        final boardsIndexSql = byName['idx_boards_owner_pos']!.toUpperCase();
        expect(boardsIndexSql, contains('OWNER_ID'));
        expect(boardsIndexSql, contains('POSITION'));
        expect(boardsIndexSql, contains('ID'));
        expect(
          byName['idx_lists_board_pos']!.toUpperCase(),
          contains('BOARD_ID'),
        );
        expect(
          byName['idx_cards_list_pos']!.toUpperCase(),
          contains('LIST_ID'),
        );
        final checklistIndexSql = byName['idx_checklist_items_card_pos']!
            .toUpperCase();
        expect(checklistIndexSql, contains('CARD_ID'));
        expect(checklistIndexSql, contains('POSITION'));
        expect(checklistIndexSql, contains('ID'));

        final checklistPlan = await database
            .customSelect(
              'EXPLAIN QUERY PLAN SELECT id FROM card_checklist_items '
              "WHERE card_id = 'c1' ORDER BY position ASC, id ASC",
            )
            .get();
        final checklistPlanDetails = [
          for (final row in checklistPlan)
            row.read<String>('detail').toUpperCase(),
        ].join(' | ');
        expect(checklistPlanDetails, contains('IDX_CHECKLIST_ITEMS_CARD_POS'));
        expect(checklistPlanDetails, isNot(contains('TEMP B-TREE')));

        final plan = await database
            .customSelect(
              'EXPLAIN QUERY PLAN SELECT id FROM boards '
              "WHERE owner_id = 'u1' ORDER BY position ASC, id ASC",
            )
            .get();
        final planDetails = [
          for (final row in plan) row.read<String>('detail').toUpperCase(),
        ].join(' | ');
        expect(planDetails, contains('IDX_BOARDS_OWNER_POS'));
        expect(planDetails, isNot(contains('TEMP B-TREE')));
      },
    );

    test(
      'ON DELETE CASCADE удаляет boards, board_lists и cards вместе с users',
      () async {
        final database = _memory();
        final boardsSql = await _tableSql(database, 'boards');
        final listsSql = await _tableSql(database, 'board_lists');
        final cardsSql = await _tableSql(database, 'cards');
        expect(boardsSql.toUpperCase(), contains('ON DELETE CASCADE'));
        expect(listsSql.toUpperCase(), contains('ON DELETE CASCADE'));
        expect(cardsSql.toUpperCase(), contains('ON DELETE CASCADE'));

        await database.customStatement(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 1)",
        );
        await database.customStatement(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b1', 'u1', 'Доска', '#1565C0', 2)",
        );
        await database.customStatement(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l1', 'b1', 'Колонка', 1024.0)",
        );
        await database.customStatement(
          'INSERT INTO cards (id, list_id, title, position, created_at) '
          "VALUES ('c1', 'l1', 'Карточка', 2048.0, 3)",
        );

        final description = await database
            .customSelect(
              'SELECT description, color_hex FROM cards '
              "WHERE id = 'c1'",
            )
            .getSingle();
        expect(description.read<String>('description'), '');
        expect(description.readNullable<String>('color_hex'), isNull);

        final listColor = await database
            .customSelect("SELECT color_hex FROM board_lists WHERE id = 'l1'")
            .getSingle();
        expect(listColor.readNullable<String>('color_hex'), isNull);

        await database.customStatement("DELETE FROM users WHERE id = 'u1'");

        expect(await _count(database, 'users'), 0);
        expect(await _count(database, 'boards'), 0);
        expect(await _count(database, 'board_lists'), 0);
        expect(await _count(database, 'cards'), 0);
      },
    );

    test('повторное открытие не пересоздаёт строки users', () async {
      final tempDir = Directory.systemTemp.createTempSync('app_database_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbPath = '${tempDir.path}/app.db';

      final first = AppDatabase(NativeDatabase(File(dbPath)));
      await first.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u1', 'user@example.com', 'hash', 1)",
      );
      await first.close();

      final second = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(second.close);
      expect(await _count(second, 'users'), 1);
    });

    test(
      'onUpgrade отказывается от миграции и не удаляет строки users',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'app_database_upgrade_',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final dbPath = '${tempDir.path}/app.db';
        final before = File(dbPath);

        final first = AppDatabase(NativeDatabase(before));
        await first.customStatement(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 1)",
        );
        await first.close();

        final upgrading = _RefusingUpgradeDatabase(NativeDatabase(before));
        addTearDown(upgrading.close);
        await expectLater(
          upgrading.customSelect('SELECT COUNT(*) AS c FROM users').get(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('No migration from schema'),
            ),
          ),
        );

        final again = AppDatabase(NativeDatabase(File(dbPath)));
        addTearDown(again.close);
        expect(await _count(again, 'users'), 1);
        expect(before.existsSync(), isTrue);
        expect(before.lengthSync(), greaterThan(0));
      },
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    test('Scenario: Дубликат email — '
        'UNIQUE COLLATE NOCASE конфликтует для разного регистра', () async {
      final database = _memory();
      final usersSql = await _tableSql(database, 'users');
      expect(usersSql.toUpperCase(), contains('COLLATE NOCASE'));
      expect(usersSql.toUpperCase(), contains('UNIQUE'));

      await database.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u1', 'user@example.com', 'hash', 1)",
      );
      await database.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u2', 'other@example.com', 'hash', 2)",
      );

      await expectLater(
        database.customStatement(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u3', 'USER@EXAMPLE.COM', 'hash', 3)",
        ),
        throwsA(isA<SqliteException>()),
      );
      expect(await _count(database, 'users'), 2);
    });
  });

  group('openspec/specs/data_model.md — backup_settings', () {
    test('enforces singleton id = 1 and retention_days '
        'range 1..3650', () async {
      final database = _memory();

      await database.settingsDao.saveBackupSettings(
        isEnabled: false,
        directoryPath: '/tmp/backups',
        backupOnStartup: false,
        retentionDays: 30,
      );
      final saved = await database.settingsDao.loadBackupSettings();
      expect(saved?.id, 1);
      expect(saved?.isEnabled, isFalse);
      expect(saved?.directoryPath, '/tmp/backups');
      expect(saved?.backupOnStartup, isFalse);
      expect(saved?.retentionDays, 30);

      await expectLater(
        database.customStatement(
          'INSERT INTO backup_settings '
          '(id, is_enabled, directory_path, backup_on_startup, retention_days) '
          "VALUES (2, 0, '', 0, 30)",
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        database.customStatement(
          'UPDATE backup_settings SET retention_days = 0 WHERE id = 1',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        database.customStatement(
          'UPDATE backup_settings SET retention_days = 3651 WHERE id = 1',
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('openspec/specs/data_model.md — user_settings', () {
    test('enforces ON DELETE CASCADE, boolean CHECK, and defaults', () async {
      final database = _memory();
      final userSettingsSql = await _tableSql(database, 'user_settings');
      expect(userSettingsSql.toUpperCase(), contains('ON DELETE CASCADE'));

      await database.customStatement(
        'INSERT INTO users (id, email, password_hash, created_at) '
        "VALUES ('u1', 'user@example.com', 'hash', 1)",
      );
      await database.customStatement(
        "INSERT INTO user_settings (user_id) VALUES ('u1')",
      );
      final inserted = await database.settingsDao.loadUserSettings('u1');
      expect(inserted, isNotNull);
      expect(inserted!.userId, 'u1');
      expect(inserted.showTodayBoard, isFalse);

      await database.settingsDao.saveShowTodayBoard(
        userId: 'u1',
        showTodayBoard: true,
      );
      final updated = await database.settingsDao.loadUserSettings('u1');
      expect(updated?.showTodayBoard, isTrue);

      await expectLater(
        database.customStatement(
          "INSERT INTO user_settings (user_id) VALUES ('missing-user')",
        ),
        throwsA(isA<SqliteException>()),
      );

      await database.customStatement("DELETE FROM users WHERE id = 'u1'");
      expect(await _count(database, 'user_settings'), 0);
    });
  });

  group('openspec/specs/data_model.md — card_checklist_items', () {
    test(
      'enforces ON DELETE CASCADE, boolean CHECK, and position > 0',
      () async {
        final database = _memory();
        final checklistSql = await _tableSql(database, 'card_checklist_items');
        expect(checklistSql.toUpperCase(), contains('ON DELETE CASCADE'));

        await database.customStatement(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('u1', 'user@example.com', 'hash', 1)",
        );
        await database.customStatement(
          'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
          "VALUES ('b1', 'u1', 'Доска', '#0079BF', 2)",
        );
        await database.customStatement(
          'INSERT INTO board_lists (id, board_id, title, position) '
          "VALUES ('l1', 'b1', 'Колонка', 1024.0)",
        );
        await database.customStatement(
          'INSERT INTO cards (id, list_id, title, position, created_at) '
          "VALUES ('c1', 'l1', 'Карточка', 1024.0, 3)",
        );
        await database.customStatement(
          'INSERT INTO card_checklist_items (id, card_id, title, position) '
          "VALUES ('i1', 'c1', 'Пункт 1', 1024.0)",
        );

        final items = await database.kanbanDao.findChecklistItemsByCard('c1');
        expect(items, hasLength(1));
        expect(items.single.isCompleted, isFalse);

        await expectLater(
          database.customStatement(
            'INSERT INTO card_checklist_items (id, card_id, title, position) '
            "VALUES ('i-pos0', 'c1', 'Плохая позиция', 0.0)",
          ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          database.customStatement(
            'INSERT INTO card_checklist_items '
            '(id, card_id, title, is_completed, position) '
            "VALUES ('i-bool2', 'c1', 'Плохой bool', 2, 1024.0)",
          ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          database.customStatement(
            'INSERT INTO card_checklist_items (id, card_id, title, position) '
            "VALUES ('i-fk', 'missing-card', 'Сирота', 1024.0)",
          ),
          throwsA(isA<SqliteException>()),
        );

        await database.customStatement("DELETE FROM users WHERE id = 'u1'");
        expect(await _count(database, 'card_checklist_items'), 0);
      },
    );
  });
}

final class _RefusingUpgradeDatabase extends AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => AppDatabase.latestSchemaVersion + 1;
}

AppDatabase _memory() {
  final database = AppDatabase(NativeDatabase.memory());
  addTearDown(database.close);
  return database;
}

Future<int> _count(AppDatabase database, String table) async {
  final sql = switch (table) {
    'users' => 'SELECT COUNT(*) AS c FROM users',
    'boards' => 'SELECT COUNT(*) AS c FROM boards',
    'board_lists' => 'SELECT COUNT(*) AS c FROM board_lists',
    'cards' => 'SELECT COUNT(*) AS c FROM cards',
    'user_settings' => 'SELECT COUNT(*) AS c FROM user_settings',
    'card_checklist_items' => 'SELECT COUNT(*) AS c FROM card_checklist_items',
    _ => throw ArgumentError.value(table, 'table'),
  };
  final row = await database.customSelect(sql).getSingle();
  return row.read<int>('c');
}

Future<String> _tableSql(AppDatabase database, String table) async {
  final row = await database
      .customSelect(
        'SELECT sql FROM sqlite_master '
        "WHERE type = 'table' AND name = ?",
        variables: [Variable<String>(table)],
      )
      .getSingle();
  return row.read<String>('sql');
}
