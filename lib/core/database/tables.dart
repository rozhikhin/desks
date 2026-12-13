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
@TableIndex(name: 'idx_boards_owner_pos', columns: {#ownerId, #position, #id})
class Boards extends Table {
  @override
  String get tableName => 'boards';

  TextColumn get id => text()();

  TextColumn get ownerId =>
      text().references(Users, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  TextColumn get colorHex => text()();

  /// Sort order inside an owner's grid (`> 0`).
  ///
  /// The schema default `1024.0` exists solely so `ALTER TABLE ... ADD COLUMN`
  /// can add a `NOT NULL` column during the `v3 -> v4` migration before the
  /// `ROW_NUMBER()` backfill; callers inserting boards must always supply an
  /// explicit value from `PositionCalculator`.
  RealColumn get position => real().withDefault(const Constant<double>(1024))();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Kanban column belonging to [Boards].
@TableIndex(name: 'idx_lists_board_pos', columns: {#boardId, #position})
class BoardLists extends Table {
  @override
  String get tableName => 'board_lists';

  TextColumn get id => text()();

  TextColumn get boardId =>
      text().references(Boards, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  RealColumn get position => real()();

  TextColumn get colorHex => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Kanban card belonging to [BoardLists].
///
/// [description] defaults to an empty string.
@TableIndex(name: 'idx_cards_list_pos', columns: {#listId, #position})
class Cards extends Table {
  @override
  String get tableName => 'cards';

  TextColumn get id => text()();

  TextColumn get listId =>
      text().references(BoardLists, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  TextColumn get description => text().withDefault(const Constant(''))();

  RealColumn get position => real()();

  TextColumn get colorHex => text().nullable()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Singleton application backup settings row (`id = 1`).
@DataClassName('BackupSettingsRow')
class BackupSettingsTable extends Table {
  @override
  String get tableName => 'backup_settings';

  IntColumn get id => integer()();

  BoolColumn get isEnabled => boolean().withDefault(const Constant(false))();

  TextColumn get directoryPath => text().withDefault(const Constant(''))();

  BoolColumn get backupOnStartup =>
      boolean().withDefault(const Constant(false))();

  IntColumn get retentionDays => integer().withDefault(const Constant(30))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const <String>[
    'CHECK (id = 1)',
    'CHECK (retention_days >= 1 AND retention_days <= 3650)',
  ];
}

/// Per-user workspace preferences (`user_settings`).
@DataClassName('UserSettingsRow')
class UserSettingsTable extends Table {
  @override
  String get tableName => 'user_settings';

  TextColumn get userId =>
      text().references(Users, #id, onDelete: KeyAction.cascade)();

  BoolColumn get showTodayBoard =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {userId};
}

/// Checklist item belonging to [Cards]. Deleting the card cascades.
@DataClassName('CardChecklistItemRow')
@TableIndex(
  name: 'idx_checklist_items_card_pos',
  columns: {#cardId, #position, #id},
)
class CardChecklistItems extends Table {
  @override
  String get tableName => 'card_checklist_items';

  TextColumn get id => text()();

  TextColumn get cardId =>
      text().references(Cards, #id, onDelete: KeyAction.cascade)();

  TextColumn get title => text()();

  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  RealColumn get position => real()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const <String>['CHECK (position > 0)'];
}
