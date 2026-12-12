import 'package:desks/core/database/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';

void main() {
  group('Drift schema snapshot & migration verification', () {
    test('AppDatabase matches drift_schemas/drift_schema_v2.json '
        '(tables and indexes)', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(2);
      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 2);
    });

    test('migrates schema v1 -> v2 creating backup_settings and working '
        'SettingsDao', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final migrated = AppDatabase(connection);
      addTearDown(migrated.close);

      await verifier.migrateAndValidate(migrated, 2);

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
      'migrates populated v1 database to v2 without losing any kanban data',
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

        await verifier.migrateAndValidate(database, 2);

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
        expect(cards, hasLength(1));
        expect(cards.single.read<String>('description'), 'Описание');

        final settingsCount = await database
            .customSelect('SELECT COUNT(*) AS c FROM backup_settings')
            .getSingle();
        expect(settingsCount.read<int>('c'), 0);
      },
    );

    test(
      'validateDatabaseSchema confirms runtime schema matches AppDatabase',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final connection = await verifier.startAt(2);
        final database = AppDatabase(connection);
        addTearDown(database.close);

        await database.validateDatabaseSchema();
      },
    );
  });
}
