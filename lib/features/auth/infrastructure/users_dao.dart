import 'package:drift/drift.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/database/tables.dart';

part 'users_dao.g.dart';

/// Reads and inserts rows in `users`.
///
/// Email lookup uses the column collation `COLLATE NOCASE`.
@DriftAccessor(tables: [Users])
class UsersDao extends DatabaseAccessor<AppDatabase> with _$UsersDaoMixin {
  /// [attachedDatabase] is the open application database.
  new(super.attachedDatabase);

  /// Inserts [entry]. A duplicate email throws a SQLite unique error.
  Future<void> insertUser(UsersCompanion entry) async {
    await into(users).insert(entry);
  }

  /// Row whose email matches [normalizedEmail] without case, if any.
  Future<User?> findByEmail(String normalizedEmail) {
    final query = select(users)
      ..where((row) => row.email.equals(normalizedEmail));
    return query.getSingleOrNull();
  }

  /// Row with primary key [id], if any.
  Future<User?> findById(String id) {
    final query = select(users)..where((row) => row.id.equals(id));
    return query.getSingleOrNull();
  }
}
