import 'package:flutter/material.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';

/// Horizontal row of columns with an explicit scrollbar.
class BoardColumns extends StatefulWidget {
  /// [lists] are already ordered. [onAddCard] receives the column id.
  const new({
    required this.lists,
    required this.onAddList,
    required this.onAddCard,
    super.key,
  });

  /// Columns of the open board, `position ASC, id ASC`.
  final List<BoardListWithCards> lists;

  /// Opens the new-column dialog.
  final VoidCallback onAddList;

  /// Opens the new-card dialog for the given column.
  final ValueChanged<UniqueId> onAddCard;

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

class _KanbanColumn extends StatefulWidget {
  const new({required this.column, required this.onAddCard, super.key});

  final BoardListWithCards column;
  final ValueChanged<UniqueId> onAddCard;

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
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.column.list.title.getOrCrash(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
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
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(cards[index].title.getOrCrash()),
                    ),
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
