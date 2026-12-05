import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/presentation/dnd/kanban_dnd.dart';

const _slotExtent = 24.0;
const _endSlotExtent = 80.0;
const _columnWidth = 280.0;
const _autoscrollEdge = 56.0;
const _autoscrollStep = 24.0;
const _autoscrollInterval = Duration(milliseconds: 40);

enum _PointerDrag { none, column, card }

/// Devices that may drag a scroll view. Mouse drags stay on the card or column.
const _scrollDragDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.unknown,
};

/// Horizontal columns with scrollbars and mouse drag-and-drop.
class BoardColumns extends StatefulWidget {
  /// [lists] are already ordered.
  const new({
    required this.lists,
    required this.onAddList,
    required this.onAddCard,
    required this.onRenameList,
    required this.onDeleteList,
    required this.onOpenCard,
    required this.onReorderList,
    required this.onMoveCard,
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

  /// Drops a column at the insertion index among the other columns.
  final void Function(UniqueId listId, int targetIndex) onReorderList;

  /// Drops a card at the insertion index of the target column.
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;

  @override
  State<BoardColumns> createState() => _BoardColumnsState();
}

class _BoardColumnsState extends State<BoardColumns> {
  final _horizontal = ScrollController();
  final GlobalKey<State<StatefulWidget>> _rowKey = GlobalKey();
  final _verticalControllers = <String, ScrollController>{};
  final _columnListKeys = <String, GlobalKey>{};
  final _verticalTimers = <String, Timer>{};
  final _verticalDeltas = <String, double>{};
  Timer? _horizontalTimer;
  double _horizontalDelta = 0;
  String? _draggingListId;
  Offset? _pointer;
  _PointerDrag _dragKind = _PointerDrag.none;

  @override
  void initState() {
    super.initState();
    _syncColumns();
  }

  @override
  void didUpdateWidget(BoardColumns oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncColumns();
  }

  @override
  void dispose() {
    _stopAutoscroll();
    _horizontal.dispose();
    for (final controller in _verticalControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncColumns() {
    final live = <String>{
      for (final column in widget.lists) column.list.id.getOrCrash(),
    };
    for (final id in _verticalControllers.keys.toList()) {
      if (live.contains(id)) {
        continue;
      }
      _stopVertical(id);
      final controller = _verticalControllers.remove(id)!;
      _columnListKeys.remove(id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    }
    for (final id in live) {
      _verticalControllers.putIfAbsent(id, ScrollController.new);
      _columnListKeys.putIfAbsent(id, GlobalKey.new);
    }
  }

  void _rememberPointer(PointerEvent event) {
    _pointer = event.position;
    if (_dragKind == _PointerDrag.none) {
      return;
    }
    _followPointer(event.position);
  }

  void _followPointer(Offset global) {
    _autoscrollHorizontal(global);
    if (_dragKind == _PointerDrag.card) {
      _autoscrollVertical(global);
      return;
    }
    _stopVerticalAutoscroll();
  }

  void _endDrag() {
    _dragKind = _PointerDrag.none;
    _stopAutoscroll();
    if (!mounted || _draggingListId == null) {
      return;
    }
    setState(() => _draggingListId = null);
  }

  void _beginColumnDrag(String listId) {
    _stopAutoscroll();
    _dragKind = _PointerDrag.column;
    setState(() => _draggingListId = listId);
    final pointer = _pointer;
    if (pointer != null) {
      _followPointer(pointer);
    }
  }

  void _beginCardDrag() {
    _stopAutoscroll();
    _dragKind = _PointerDrag.card;
    final pointer = _pointer;
    if (pointer != null) {
      _followPointer(pointer);
    }
  }

  void _autoscrollHorizontal(Offset global) {
    final zone = _edgeZone(_rowKey, global, Axis.horizontal);
    if (zone == null || zone == 0) {
      _stopHorizontal();
      return;
    }
    _horizontalDelta = zone * _autoscrollStep;
    _horizontalTimer ??= Timer.periodic(_autoscrollInterval, (_) {
      _nudge(_horizontal, _horizontalDelta);
    });
  }

  void _autoscrollVertical(Offset global) {
    final keep = <String>{};
    for (final entry in _columnListKeys.entries) {
      final zone = _edgeZone(entry.value, global, Axis.vertical);
      if (zone == null || zone == 0) {
        continue;
      }
      keep.add(entry.key);
      _ensureVertical(entry.key, zone * _autoscrollStep);
    }
    for (final id in _verticalTimers.keys.toList()) {
      if (!keep.contains(id)) {
        _stopVertical(id);
      }
    }
  }

  void _ensureVertical(String listId, double delta) {
    _verticalDeltas[listId] = delta;
    if (_verticalTimers.containsKey(listId)) {
      return;
    }
    final controller = _verticalControllers[listId];
    if (controller == null) {
      return;
    }
    _verticalTimers[listId] = Timer.periodic(_autoscrollInterval, (_) {
      final step = _verticalDeltas[listId];
      if (step == null) {
        return;
      }
      _nudge(controller, step);
    });
  }

  void _nudge(ScrollController controller, double delta) {
    if (!mounted || !controller.hasClients) {
      return;
    }
    final position = controller.position;
    if (!position.hasContentDimensions) {
      return;
    }
    final next = (controller.offset + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == controller.offset) {
      return;
    }
    controller.jumpTo(next);
  }

  int? _edgeZone(GlobalKey key, Offset global, Axis axis) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) {
      return null;
    }
    final local = box.globalToLocal(global);
    final size = box.size;
    final inside =
        local.dx >= 0 &&
        local.dx <= size.width &&
        local.dy >= 0 &&
        local.dy <= size.height;
    if (!inside) {
      return null;
    }
    final primary = axis == Axis.horizontal ? local.dx : local.dy;
    final extent = axis == Axis.horizontal ? size.width : size.height;
    if (primary <= _autoscrollEdge) {
      return -1;
    }
    if (primary >= extent - _autoscrollEdge) {
      return 1;
    }
    return 0;
  }

  void _stopHorizontal() {
    _horizontalTimer?.cancel();
    _horizontalTimer = null;
  }

  void _stopVertical(String listId) {
    _verticalTimers.remove(listId)?.cancel();
    _verticalDeltas.remove(listId);
  }

  void _stopVerticalAutoscroll() {
    _verticalTimers.keys.toList().forEach(_stopVertical);
  }

  void _stopAutoscroll() {
    _stopHorizontal();
    _stopVerticalAutoscroll();
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context)
        .copyWith(dragDevices: _scrollDragDevices);
    return Listener(
      onPointerDown: _rememberPointer,
      onPointerMove: _rememberPointer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ScrollConfiguration(
          behavior: behavior,
          child: Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            child: SingleChildScrollView(
              key: _rowKey,
              controller: _horizontal,
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < widget.lists.length; index++) ...[
                    _ColumnSlot(
                      slotIndex: index,
                      onReorderList: widget.onReorderList,
                    ),
                    SizedBox(
                      width: _columnWidth,
                      child: _KanbanColumn(
                        key: ValueKey<String>(
                          widget.lists[index].list.id.getOrCrash(),
                        ),
                        column: widget.lists[index],
                        sourceIndex: index,
                        controller:
                            _verticalControllers[widget.lists[index].list.id
                                .getOrCrash()]!,
                        listKey:
                            _columnListKeys[widget.lists[index].list.id
                                .getOrCrash()]!,
                        dimmed:
                            _draggingListId ==
                            widget.lists[index].list.id.getOrCrash(),
                        onAddCard: widget.onAddCard,
                        onRenameList: widget.onRenameList,
                        onDeleteList: widget.onDeleteList,
                        onOpenCard: widget.onOpenCard,
                        onReorderList: widget.onReorderList,
                        onMoveCard: widget.onMoveCard,
                        onColumnDragStarted: _beginColumnDrag,
                        onCardDragStarted: _beginCardDrag,
                        onDragEnded: _endDrag,
                      ),
                    ),
                  ],
                  _ColumnSlot(
                    slotIndex: widget.lists.length,
                    onReorderList: widget.onReorderList,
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
        ),
      ),
    );
  }
}

class _ColumnSlot extends StatelessWidget {
  const new({required this.slotIndex, required this.onReorderList});

  final int slotIndex;
  final void Function(UniqueId listId, int targetIndex) onReorderList;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: columnSlotKey(slotIndex),
      width: _slotExtent,
      child: DragTarget<ColumnDragData>(
        onWillAcceptWithDetails: (details) {
          return !isNoOpDrop(
            slotIndex: slotIndex,
            sourceIndex: details.data.sourceIndex,
            sameContainer: true,
          );
        },
        onAcceptWithDetails: (details) {
          onReorderList(
            details.data.listId,
            targetIndexForSlot(
              slotIndex: slotIndex,
              sourceIndex: details.data.sourceIndex,
              sameContainer: true,
            ),
          );
        },
        builder: (context, candidate, rejected) {
          return _DropHint(visible: candidate.isNotEmpty);
        },
      ),
    );
  }
}

class _DropHint extends StatelessWidget {
  const new({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const ColoredBox(
        color: Colors.transparent,
        child: SizedBox.expand(),
      );
    }
    return ColoredBox(
      key: kanbanInsertionIndicatorKey,
      color: Theme.of(context).colorScheme.primary,
      child: const SizedBox.expand(),
    );
  }
}

enum _ColumnAction { rename, delete }

class _KanbanColumn extends StatelessWidget {
  const new({
    required this.column,
    required this.sourceIndex,
    required this.controller,
    required this.listKey,
    required this.dimmed,
    required this.onAddCard,
    required this.onRenameList,
    required this.onDeleteList,
    required this.onOpenCard,
    required this.onReorderList,
    required this.onMoveCard,
    required this.onColumnDragStarted,
    required this.onCardDragStarted,
    required this.onDragEnded,
    super.key,
  });

  final BoardListWithCards column;
  final int sourceIndex;
  final ScrollController controller;
  final GlobalKey listKey;
  final bool dimmed;
  final ValueChanged<UniqueId> onAddCard;
  final ValueChanged<BoardList> onRenameList;
  final ValueChanged<BoardList> onDeleteList;
  final ValueChanged<KanbanCard> onOpenCard;
  final void Function(UniqueId listId, int targetIndex) onReorderList;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final ValueChanged<String> onColumnDragStarted;
  final VoidCallback onCardDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    final listId = column.list.id.getOrCrash();
    final title = column.list.title.getOrCrash();
    final body = Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Draggable<ColumnDragData>(
                    key: columnHandleKey(listId),
                    data: ColumnDragData(
                      listId: column.list.id,
                      sourceIndex: sourceIndex,
                    ),
                    maxSimultaneousDrags: 1,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    feedback: _DragFeedback(label: title),
                    onDragStarted: () => onColumnDragStarted(listId),
                    onDragEnd: (_) => onDragEnded(),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.grab,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<_ColumnAction>(
                  tooltip: 'Действия с колонкой',
                  onSelected: (action) {
                    switch (action) {
                      case _ColumnAction.rename:
                        onRenameList(column.list);
                      case _ColumnAction.delete:
                        onDeleteList(column.list);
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
            child: KeyedSubtree(
              key: listKey,
              child: Scrollbar(
                controller: controller,
                thumbVisibility: true,
                child: _CardList(
                  column: column,
                  controller: controller,
                  onOpenCard: onOpenCard,
                  onMoveCard: onMoveCard,
                  onCardDragStarted: onCardDragStarted,
                  onDragEnded: onDragEnded,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => onAddCard(column.list.id),
                child: const Text('Добавить карточку'),
              ),
            ),
          ),
        ],
      ),
    );
    return Opacity(opacity: dimmed ? 0.4 : 1, child: body);
  }
}

class _CardList extends StatelessWidget {
  const new({
    required this.column,
    required this.controller,
    required this.onOpenCard,
    required this.onMoveCard,
    required this.onCardDragStarted,
    required this.onDragEnded,
  });

  final BoardListWithCards column;
  final ScrollController controller;
  final ValueChanged<KanbanCard> onOpenCard;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final VoidCallback onCardDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    final cards = column.cards;
    final listId = column.list.id;
    if (cards.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : _endSlotExtent;
          return ListView(
            controller: controller,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              SizedBox(
                height: height,
                child: _CardSlot(
                  slotKey: emptyColumnKey(listId.getOrCrash()),
                  slotIndex: 0,
                  listId: listId,
                  onMoveCard: onMoveCard,
                ),
              ),
            ],
          );
        },
      );
    }
    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: cards.length + 1,
      itemBuilder: (context, index) {
        if (index == cards.length) {
          return _CardSlot(
            slotKey: cardSlotKey(listId.getOrCrash(), index),
            slotIndex: index,
            listId: listId,
            minHeight: _endSlotExtent,
            onMoveCard: onMoveCard,
          );
        }
        final card = cards[index];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CardSlot(
              slotKey: cardSlotKey(listId.getOrCrash(), index),
              slotIndex: index,
              listId: listId,
              onMoveCard: onMoveCard,
            ),
            _CardDraggable(
              card: card,
              sourceIndex: index,
              onOpenCard: onOpenCard,
              onDragStarted: onCardDragStarted,
              onDragEnded: onDragEnded,
            ),
          ],
        );
      },
    );
  }
}

class _CardSlot extends StatelessWidget {
  const new({
    required this.slotKey,
    required this.slotIndex,
    required this.listId,
    required this.onMoveCard,
    this.minHeight = _slotExtent,
  });

  final Key slotKey;
  final int slotIndex;
  final UniqueId listId;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: slotKey,
      height: minHeight,
      width: double.infinity,
      child: DragTarget<CardDragData>(
        onWillAcceptWithDetails: (details) {
          return !isNoOpDrop(
            slotIndex: slotIndex,
            sourceIndex: details.data.sourceIndex,
            sameContainer: details.data.sourceListId == listId,
          );
        },
        onAcceptWithDetails: (details) {
          onMoveCard(
            details.data.cardId,
            listId,
            targetIndexForSlot(
              slotIndex: slotIndex,
              sourceIndex: details.data.sourceIndex,
              sameContainer: details.data.sourceListId == listId,
            ),
          );
        },
        builder: (context, candidate, rejected) {
          return _DropHint(visible: candidate.isNotEmpty);
        },
      ),
    );
  }
}

class _CardDraggable extends StatelessWidget {
  const new({
    required this.card,
    required this.sourceIndex,
    required this.onOpenCard,
    required this.onDragStarted,
    required this.onDragEnded,
  });

  final KanbanCard card;
  final int sourceIndex;
  final ValueChanged<KanbanCard> onOpenCard;
  final VoidCallback onDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    return Draggable<CardDragData>(
      data: CardDragData(
        cardId: card.id,
        sourceListId: card.listId,
        sourceIndex: sourceIndex,
      ),
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _DragFeedback(label: card.title.getOrCrash()),
      childWhenDragging: Opacity(
        opacity: 0.4,
        child: _CardTile(card: card, onTap: () => onOpenCard(card)),
      ),
      onDragStarted: onDragStarted,
      onDragEnd: (_) => onDragEnded(),
      child: _CardTile(card: card, onTap: () => onOpenCard(card)),
    );
  }
}

class _DragFeedback extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _columnWidth),
        child: Padding(padding: const EdgeInsets.all(12), child: Text(label)),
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
