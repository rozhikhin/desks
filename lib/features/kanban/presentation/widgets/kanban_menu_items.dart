import 'package:flutter/material.dart';

/// Actions available in a board's popup menu on `/boards` and `/boards/:id`.
enum BoardMenuAction {
  /// Open the rename-board dialog.
  rename,

  /// Open the board color-picker dialog.
  changeColor,

  /// Open the delete-board confirmation dialog.
  delete,
}

/// Builds a dense icon + label [PopupMenuItem] for kanban popup menus.
PopupMenuItem<T> buildKanbanMenuItem<T>({
  required T value,
  required IconData icon,
  required String label,
}) {
  return PopupMenuItem<T>(
    value: value,
    child: ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
    ),
  );
}

/// Standard menu entries shared between `/boards` tiles and board detail AppBar.
List<PopupMenuEntry<BoardMenuAction>> buildBoardMenuItems() {
  return [
    buildKanbanMenuItem(
      value: BoardMenuAction.rename,
      icon: Icons.edit_outlined,
      label: 'Переименовать',
    ),
    buildKanbanMenuItem(
      value: BoardMenuAction.changeColor,
      icon: Icons.palette_outlined,
      label: 'Изменить цвет',
    ),
    buildKanbanMenuItem(
      value: BoardMenuAction.delete,
      icon: Icons.delete_outline,
      label: 'Удалить',
    ),
  ];
}
