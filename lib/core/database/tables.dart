import 'package:drift/drift.dart';

/// Local account. [email] compares without case.
class Users extends Table {
  @override
  String get tableName => 'users';

  TextColumn get id => text()();

  TextColumn get email =>
      text().customConstraint('NOT NULL UNIQUE COLLATE NOCASE')();

  TextColumn get passwordHash => text()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Board owned by [Users]. Deleting the owner deletes the board.
class Boards extends Table {
  @override
  String get tableName => 'boards';

  TextColumn get id => text()();

  TextColumn get ownerId =>
      text().references(Users, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  TextColumn get colorHex => text()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Kanban column belonging to [Boards].
class BoardLists extends Table {
  @override
  String get tableName => 'board_lists';

  TextColumn get id => text()();

  TextColumn get boardId =>
      text().references(Boards, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  RealColumn get position => real()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Kanban card belonging to [BoardLists].
///
/// [description] defaults to an empty string.
class Cards extends Table {
  @override
  String get tableName => 'cards';

  TextColumn get id => text()();

  TextColumn get listId =>
      text().references(BoardLists, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  TextColumn get description => text().withDefault(const Constant(''))();

  RealColumn get position => real()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
