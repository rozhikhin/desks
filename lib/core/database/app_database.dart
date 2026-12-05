import 'package:drift/drift.dart';
import 'package:trello_clone/core/database/tables.dart';
import 'package:trello_clone/features/auth/infrastructure/users_dao.dart';
import 'package:trello_clone/features/kanban/infrastructure/kanban_dao.dart';

part 'app_database.g.dart';

/// SQLite schema version 1. Open with a [QueryExecutor].
///
/// Production passes `NativeDatabase(File(dbPath))`. Tests pass
/// `NativeDatabase.memory()`. Migrations never delete user tables.
@DriftDatabase(
  tables: [Users, Boards, BoardLists, Cards],
  daos: [UsersDao, KanbanDao],
)
class AppDatabase extends _$AppDatabase {
  /// [e] is the already chosen SQLite connection.
  new(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (migrator) async {
        await migrator.createAll();
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_boards_owner_created '
          'ON boards(owner_id, created_at DESC);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_lists_board_pos '
          'ON board_lists(board_id, position);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_cards_list_pos '
          'ON cards(list_id, position);',
        );
      },
      onUpgrade: (migrator, from, to) {
        // No destructive fallback: refuse to stamp a version we cannot migrate.
        return Future<void>.error(
          StateError(
            'No migration from schema $from to $to '
            '(database ${migrator.database.schemaVersion}).',
          ),
        );
      },
      beforeOpen: (_) {
        return customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }
}
