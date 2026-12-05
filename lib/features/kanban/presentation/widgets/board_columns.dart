import 'package:flutter/material.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';

/// Horizontal row of columns with an explicit scrollbar.
class BoardColumns extends StatefulWidget {
  /// [lists] are already ordered.
  const new({
    required this.lists,
    required this.onAddList,
    required this.onAddCard,
    required this.onRenameList,
    required this.onDeleteList,
    required this.onOpenCard,
    super.key,
  });

  /// Columns of the open board, `position ASC, id ASC`.
  final List<BoardListWithCards> lists;

  /// Opens the new-column dialog.
  final VoidCallback onAddList;

  /// Opens the new-card dialog for the given column.
  final ValueChanged<UniqueId> onAddCard;

  /// Opens the rename-column dialog.
  final ValueChanged<BoardList> onRenameList;

  /// Opens the delete-column confirmation dialog.
  final ValueChanged<BoardList> onDeleteList;

  /// Opens the edit-card dialog.
  final ValueChanged<KanbanCard> onOpenCard;

  @override
  State<BoardColumns> createState() => _BoardColumnsState();
}

class _BoardColumnsState extends State<BoardColumns> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final column in widget.lists)
                SizedBox(
                  width: 280,
                  child: _KanbanColumn(
                    key: ValueKey<String>(column.list.id.getOrCrash()),
                    column: column,
                    onAddCard: widget.onAddCard,
                    onRenameList: widget.onRenameList,
                    onDeleteList: widget.onDeleteList,
                    onOpenCard: widget.onOpenCard,
                  ),
                ),
              Align(
                alignment: Alignment.topLeft,
                widthFactor: 1,
                child: TextButton(
                  onPressed: widget.onAddList,
                  child: const Text('Добавить колонку'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ColumnAction { rename, delete }

class _KanbanColumn extends StatefulWidget {
  const new({
    required this.column,
    required this.onAddCard,
    required this.onRenameList,
    required this.onDeleteList,
    required this.onOpenCard,
    super.key,
  });

  final BoardListWithCards column;
  final ValueChanged<UniqueId> onAddCard;
  final ValueChanged<BoardList> onRenameList;
  final ValueChanged<BoardList> onDeleteList;
  final ValueChanged<KanbanCard> onOpenCard;

  @override
  State<_KanbanColumn> createState() => _KanbanColumnState();
}

class _KanbanColumnState extends State<_KanbanColumn> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.column.cards;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.column.list.title.getOrCrash(),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PopupMenuButton<_ColumnAction>(
                  tooltip: 'Действия с колонкой',
                  onSelected: (action) {
                    switch (action) {
                      case _ColumnAction.rename:
                        widget.onRenameList(widget.column.list);
                      case _ColumnAction.delete:
                        widget.onDeleteList(widget.column.list);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _ColumnAction.rename,
                      child: Text('Переименовать'),
                    ),
                    PopupMenuItem(
                      value: _ColumnAction.delete,
                      child: Text('Удалить'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              controller: _controller,
              thumbVisibility: true,
              child: ListView.builder(
                controller: _controller,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: cards.length,
                itemBuilder: (context, index) {
                  return _CardTile(
                    card: cards[index],
                    onTap: () => widget.onOpenCard(cards[index]),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => widget.onAddCard(widget.column.list.id),
                child: const Text('Добавить карточку'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const new({required this.card, required this.onTap});

  final KanbanCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = card.description.getOrCrash();
    return Card(
      key: ValueKey<String>(card.id.getOrCrash()),
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(card.title.getOrCrash()),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
