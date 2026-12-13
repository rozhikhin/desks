// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kanban_dao.dart';

// ignore_for_file: type=lint
mixin _$KanbanDaoMixin on DatabaseAccessor<AppDatabase> {
  $UsersTable get users => attachedDatabase.users;
  $BoardsTable get boards => attachedDatabase.boards;
  $BoardListsTable get boardLists => attachedDatabase.boardLists;
  $CardsTable get cards => attachedDatabase.cards;
  $CardChecklistItemsTable get cardChecklistItems =>
      attachedDatabase.cardChecklistItems;
  KanbanDaoManager get managers => KanbanDaoManager(this);
}

class KanbanDaoManager {
  final _$KanbanDaoMixin _db;
  KanbanDaoManager(this._db);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$BoardsTableTableManager get boards =>
      $$BoardsTableTableManager(_db.attachedDatabase, _db.boards);
  $$BoardListsTableTableManager get boardLists =>
      $$BoardListsTableTableManager(_db.attachedDatabase, _db.boardLists);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db.attachedDatabase, _db.cards);
  $$CardChecklistItemsTableTableManager get cardChecklistItems =>
      $$CardChecklistItemsTableTableManager(
        _db.attachedDatabase,
        _db.cardChecklistItems,
      );
}
