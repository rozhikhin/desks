import 'package:desks/core/database/tables.dart';
import 'package:desks/features/auth/infrastructure/users_dao.dart';
import 'package:desks/features/kanban/infrastructure/kanban_dao.dart';
import 'package:desks/features/settings/infrastructure/settings_dao.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// SQLite schema version 6. Open with a [QueryExecutor].
///
/// Production passes `NativeDatabase(File(dbPath))`. Tests pass
/// `NativeDatabase.memory()`. Migrations never delete user tables.
@DriftDatabase(
  tables: [
    Users,
    Boards,
    BoardLists,
    Cards,
    BackupSettingsTable,
    UserSettingsTable,
    CardChecklistItems,
  ],
  daos: [UsersDao, KanbanDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  /// [e] is the already chosen SQLite connection.
  new(super.e);

  /// Single source of truth for the current database schema version.
  static const int latestSchemaVersion = 6;

  @override
  int get schemaVersion => latestSchemaVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (migrator) async {
        await migrator.createAll();
      },
      onUpgrade: (migrator, from, to) async {
        // No destructive fallback: refuse to stamp any unknown version pair.
        if (from < 1 || from >= to || to > latestSchemaVersion) {
          throw StateError(
            'No migration from schema $from to $to '
            '(database ${migrator.database.schemaVersion}).',
          );
        }
        if (from < 2 && to >= 2) {
          await migrator.createTable(backupSettingsTable);
        }
        if (from < 3 && to >= 3) {
          await migrator.addColumn(boardLists, boardLists.colorHex);
          await migrator.addColumn(cards, cards.colorHex);
        }
        if (from < 4 && to >= 4) {
          await migrator.addColumn(boards, boards.position);
          await customStatement('''
            UPDATE boards
            SET position = ranked.new_pos
            FROM (
              SELECT
                id,
                ROW_NUMBER() OVER (
                  PARTITION BY owner_id
                  ORDER BY created_at DESC, id ASC
                ) * 1024.0 AS new_pos
              FROM boards
            ) AS ranked
            WHERE boards.id = ranked.id;
          ''');
          await customStatement(
            'DROP INDEX IF EXISTS idx_boards_owner_created;',
          );
          await migrator.createIndex(idxBoardsOwnerPos);
        }
        if (from < 5 && to >= 5) {
          await migrator.createTable(userSettingsTable);
        }
        if (from < 6 && to >= 6) {
          await migrator.createTable(cardChecklistItems);
          await migrator.createIndex(idxChecklistItemsCardPos);
        }
      },
      beforeOpen: (_) async {
        await customStatement('PRAGMA foreign_keys = ON;');
        await customStatement('PRAGMA busy_timeout = 5000;');
      },
    );
  }
}
