import 'package:desks/core/database/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';

void main() {
  group('Drift schema snapshot & migration verification', () {
    test('AppDatabase matches drift_schemas/drift_schema_v3.json '
        '(tables and indexes)', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(3);
      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 3);
    });

    test('migrates schema v1 -> v3 creating backup_settings, nullable '
        'color_hex columns, and working SettingsDao', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final migrated = AppDatabase(connection);
      addTearDown(migrated.close);

      await verifier.migrateAndValidate(migrated, 3);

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

    test(
      'migrates populated v1 database to v3 without losing any kanban data',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final schema = await verifier.schemaAt(1);
        schema.rawDatabase
          ..execute('PRAGMA foreign_keys = ON;')
          ..execute(
            'INSERT INTO users (id, email, password_hash, created_at) '
            "VALUES ('u1', 'user@example.com', 'hash', 100)",
          )
          ..execute(
            'INSERT INTO boards (id, owner_id, title, color_hex, created_at) '
            "VALUES ('b1', 'u1', 'Работа', '#0079BF', 200)",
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

        await verifier.migrateAndValidate(database, 3);

        final users = await database.customSelect('SELECT * FROM users').get();
        final boards = await database
            .customSelect('SELECT * FROM boards')
            .get();
        final lists = await database
            .customSelect('SELECT * FROM board_lists')
            .get();
        final cards = await database.customSelect('SELECT * FROM cards').get();

        expect(users, hasLength(1));
        expect(users.single.read<String>('email'), 'user@example.com');
        expect(boards, hasLength(1));
        expect(boards.single.read<String>('title'), 'Работа');
        expect(lists, hasLength(1));
        expect(lists.single.read<String>('title'), 'Сделать');
        expect(lists.single.readNullable<String>('color_hex'), isNull);
        expect(cards, hasLength(1));
        expect(cards.single.read<String>('description'), 'Описание');
        expect(cards.single.readNullable<String>('color_hex'), isNull);

        final settingsCount = await database
            .customSelect('SELECT COUNT(*) AS c FROM backup_settings')
            .getSingle();
        expect(settingsCount.read<int>('c'), 0);
      },
    );

    test('migrates populated v2 database to v3 preserving backup_settings and '
        'allowing nullable color_hex on board_lists and cards', () async {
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
          "VALUES ('b1', 'u1', 'Работа', '#0079BF', 200)",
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

      await verifier.migrateAndValidate(database, 3);

      final lists = await database
          .customSelect('SELECT * FROM board_lists')
          .get();
      final cards = await database.customSelect('SELECT * FROM cards').get();
      expect(lists.single.readNullable<String>('color_hex'), isNull);
      expect(cards.single.readNullable<String>('color_hex'), isNull);

      final settings = await database.settingsDao.loadBackupSettings();
      expect(settings?.isEnabled, isTrue);
      expect(settings?.directoryPath, '/tmp/backups');
      expect(settings?.backupOnStartup, isTrue);
      expect(settings?.retentionDays, 45);

      await database.customStatement(
        "UPDATE board_lists SET color_hex = '#D29034' WHERE id = 'l1'",
      );
      await database.customStatement(
        "UPDATE cards SET color_hex = '#B04632' WHERE id = 'c1'",
      );
      final updatedList = await database
          .customSelect("SELECT color_hex FROM board_lists WHERE id = 'l1'")
          .getSingle();
      final updatedCard = await database
          .customSelect("SELECT color_hex FROM cards WHERE id = 'c1'")
          .getSingle();
      expect(updatedList.readNullable<String>('color_hex'), '#D29034');
      expect(updatedCard.readNullable<String>('color_hex'), '#B04632');
    });

    test(
      'validateDatabaseSchema confirms runtime schema matches AppDatabase',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final connection = await verifier.startAt(3);
        final database = AppDatabase(connection);
        addTearDown(database.close);

        await database.validateDatabaseSchema();
      },
    );
  });
}
