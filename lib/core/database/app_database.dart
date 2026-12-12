import 'package:desks/core/database/tables.dart';
import 'package:desks/features/auth/infrastructure/users_dao.dart';
import 'package:desks/features/kanban/infrastructure/kanban_dao.dart';
import 'package:drift/drift.dart';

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

  /// Single source of truth for the current database schema version.
  static const int latestSchemaVersion = 1;

  @override
  int get schemaVersion => latestSchemaVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (migrator) async {
        await migrator.createAll();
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
      beforeOpen: (_) async {
        await customStatement('PRAGMA foreign_keys = ON;');
        await customStatement('PRAGMA busy_timeout = 5000;');
      },
    );
  }
}
