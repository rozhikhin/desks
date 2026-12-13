import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_menu_items.dart';
import 'package:flutter/material.dart';

const _columnSlotExtent = 24.0;
const _cardTopSlotExtent = 4.0;
const _cardSlotExtent = 6.0;
const _cardInsertionHintHeight = 4.0;
const _endSlotExtent = 80.0;
const _columnWidth = 280.0;
const _cardListHorizontalPadding = 8.0;
const _cardWidth = _columnWidth - _cardListHorizontalPadding * 2;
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
    required this.onChangeListColor,
    required this.onDeleteList,
    required this.onOpenCard,
    required this.onChangeCardColor,
    required this.onMoveCardToBoard,
    required this.onCopyCard,
    required this.onDeleteCard,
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

  /// Opens the color-picker dialog for the given column.
  final ValueChanged<BoardList> onChangeListColor;

  /// Opens the delete-column confirmation dialog.
  final ValueChanged<BoardList> onDeleteList;

  /// Opens the edit-card dialog.
  final ValueChanged<KanbanCard> onOpenCard;

  /// Opens the color-picker dialog for the given card.
  final ValueChanged<KanbanCard> onChangeCardColor;

  /// Opens the move-card-to-board dialog for the given card.
  final ValueChanged<KanbanCard> onMoveCardToBoard;

  /// Opens the copy-card dialog for the given card.
  final ValueChanged<KanbanCard> onCopyCard;

  /// Opens the delete-card confirmation dialog.
  final ValueChanged<KanbanCard> onDeleteCard;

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
  String? _draggingCardId;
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
    if (!mounted || (_draggingListId == null && _draggingCardId == null)) {
      return;
    }
    setState(() {
      _draggingListId = null;
      _draggingCardId = null;
    });
  }

  void _beginColumnDrag(String listId) {
    _stopAutoscroll();
    _dragKind = _PointerDrag.column;
    setState(() {
      _draggingListId = listId;
      _draggingCardId = null;
    });
    final pointer = _pointer;
    if (pointer != null) {
      _followPointer(pointer);
    }
  }

  void _beginCardDrag(String cardId) {
    _stopAutoscroll();
    _dragKind = _PointerDrag.card;
    setState(() {
      _draggingListId = null;
      _draggingCardId = cardId;
    });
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
                        draggingCardId: _draggingCardId,
                        onAddCard: widget.onAddCard,
                        onRenameList: widget.onRenameList,
                        onChangeListColor: widget.onChangeListColor,
                        onDeleteList: widget.onDeleteList,
                        onOpenCard: widget.onOpenCard,
                        onChangeCardColor: widget.onChangeCardColor,
                        onMoveCardToBoard: widget.onMoveCardToBoard,
                        onCopyCard: widget.onCopyCard,
                        onDeleteCard: widget.onDeleteCard,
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
      width: _columnSlotExtent,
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
          return _DropHint(visible: candidate.isNotEmpty, fillSlot: true);
        },
      ),
    );
  }
}

class _DropHint extends StatelessWidget {
  const new({
    required this.visible,
    this.alignTop = false,
    this.fillSlot = false,
  });

  final bool visible;
  final bool alignTop;
  final bool fillSlot;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const ColoredBox(
        color: Colors.transparent,
        child: SizedBox.expand(),
      );
    }
    final color = Theme.of(context).colorScheme.primary;
    if (fillSlot) {
      return ColoredBox(
        key: kanbanInsertionIndicatorKey,
        color: color,
        child: const SizedBox.expand(),
      );
    }
    return Align(
      alignment: alignTop ? Alignment.topCenter : Alignment.center,
      child: SizedBox(
        height: _cardInsertionHintHeight,
        width: double.infinity,
        child: DecoratedBox(
          key: kanbanInsertionIndicatorKey,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

enum _ColumnAction { rename, changeColor, delete }

class _KanbanColumn extends StatelessWidget {
  const new({
    required this.column,
    required this.sourceIndex,
    required this.controller,
    required this.listKey,
    required this.dimmed,
    required this.draggingCardId,
    required this.onAddCard,
    required this.onRenameList,
    required this.onChangeListColor,
    required this.onDeleteList,
    required this.onOpenCard,
    required this.onChangeCardColor,
    required this.onMoveCardToBoard,
    required this.onCopyCard,
    required this.onDeleteCard,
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
  final String? draggingCardId;
  final ValueChanged<UniqueId> onAddCard;
  final ValueChanged<BoardList> onRenameList;
  final ValueChanged<BoardList> onChangeListColor;
  final ValueChanged<BoardList> onDeleteList;
  final ValueChanged<KanbanCard> onOpenCard;
  final ValueChanged<KanbanCard> onChangeCardColor;
  final ValueChanged<KanbanCard> onMoveCardToBoard;
  final ValueChanged<KanbanCard> onCopyCard;
  final ValueChanged<KanbanCard> onDeleteCard;
  final void Function(UniqueId listId, int targetIndex) onReorderList;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final ValueChanged<String> onColumnDragStarted;
  final ValueChanged<String> onCardDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    final listId = column.list.id.getOrCrash();
    final title = column.list.title.getOrCrash();
    final colorHex = column.list.color?.getOrCrash();
    final colorScheme = Theme.of(context).colorScheme;
    final body = Material(
      color: columnSurfaceColor(colorScheme, colorHex),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (colorHex != null)
            SizedBox(
              key: columnColorStripKey(listId),
              height: 5,
              width: double.infinity,
              child: ColoredBox(color: colorFromBoardHex(colorHex)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 4, 0),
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
                        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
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
                      case _ColumnAction.changeColor:
                        onChangeListColor(column.list);
                      case _ColumnAction.delete:
                        onDeleteList(column.list);
                    }
                  },
                  itemBuilder: (_) => [
                    buildKanbanMenuItem(
                      value: _ColumnAction.rename,
                      icon: Icons.edit_outlined,
                      label: 'Переименовать',
                    ),
                    buildKanbanMenuItem(
                      value: _ColumnAction.changeColor,
                      icon: Icons.palette_outlined,
                      label: 'Изменить цвет',
                    ),
                    buildKanbanMenuItem(
                      value: _ColumnAction.delete,
                      icon: Icons.delete_outline,
                      label: 'Удалить',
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
                  draggingCardId: draggingCardId,
                  onOpenCard: onOpenCard,
                  onChangeCardColor: onChangeCardColor,
                  onMoveCardToBoard: onMoveCardToBoard,
                  onCopyCard: onCopyCard,
                  onDeleteCard: onDeleteCard,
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

class _CardList extends StatefulWidget {
  const new({
    required this.column,
    required this.controller,
    required this.draggingCardId,
    required this.onOpenCard,
    required this.onChangeCardColor,
    required this.onMoveCardToBoard,
    required this.onCopyCard,
    required this.onDeleteCard,
    required this.onMoveCard,
    required this.onCardDragStarted,
    required this.onDragEnded,
  });

  final BoardListWithCards column;
  final ScrollController controller;
  final String? draggingCardId;
  final ValueChanged<KanbanCard> onOpenCard;
  final ValueChanged<KanbanCard> onChangeCardColor;
  final ValueChanged<KanbanCard> onMoveCardToBoard;
  final ValueChanged<KanbanCard> onCopyCard;
  final ValueChanged<KanbanCard> onDeleteCard;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final ValueChanged<String> onCardDragStarted;
  final VoidCallback onDragEnded;

  @override
  State<_CardList> createState() => _CardListState();
}

typedef _HalfHoverEntry = ({int slotIndex, String source});

class _CardListState extends State<_CardList> {
  final Set<_HalfHoverEntry> _hoveredHalfTargets = <_HalfHoverEntry>{};

  @override
  void didUpdateWidget(_CardList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draggingCardId == null && oldWidget.draggingCardId != null) {
      _hoveredHalfTargets.clear();
    }
  }

  void _setHalfHover(int slotIndex, String source, {required bool active}) {
    if (!mounted) {
      return;
    }
    final entry = (slotIndex: slotIndex, source: source);
    final changed = active
        ? _hoveredHalfTargets.add(entry)
        : _hoveredHalfTargets.remove(entry);
    if (changed) {
      setState(() {});
    }
  }

  void _clearHalfHovers() {
    if (!mounted || _hoveredHalfTargets.isEmpty) {
      return;
    }
    setState(_hoveredHalfTargets.clear);
  }

  bool _isSlotHighlighted(int slotIndex) {
    for (final entry in _hoveredHalfTargets) {
      if (entry.slotIndex == slotIndex) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.column.cards;
    final listId = widget.column.list.id;
    const listPadding = EdgeInsets.symmetric(
      horizontal: _cardListHorizontalPadding,
    );
    if (cards.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : _endSlotExtent;
          return ListView(
            controller: widget.controller,
            padding: listPadding,
            children: [
              SizedBox(
                height: height,
                child: _CardSlot(
                  slotKey: emptyColumnKey(listId.getOrCrash()),
                  slotIndex: 0,
                  listId: listId,
                  fillSlot: true,
                  onMoveCard: widget.onMoveCard,
                ),
              ),
            ],
          );
        },
      );
    }
    return ListView.builder(
      controller: widget.controller,
      padding: listPadding,
      itemCount: cards.length + 1,
      itemBuilder: (context, index) {
        if (index == cards.length) {
          return _CardSlot(
            slotKey: cardSlotKey(listId.getOrCrash(), index),
            slotIndex: index,
            listId: listId,
            minHeight: _endSlotExtent,
            alignHintTop: true,
            highlighted: _isSlotHighlighted(index),
            onMoveCard: widget.onMoveCard,
          );
        }
        final card = cards[index];
        final cardId = card.id.getOrCrash();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardSlot(
              slotKey: cardSlotKey(listId.getOrCrash(), index),
              slotIndex: index,
              listId: listId,
              minHeight: index == 0 ? _cardTopSlotExtent : _cardSlotExtent,
              highlighted: _isSlotHighlighted(index),
              onMoveCard: widget.onMoveCard,
            ),
            _CardItem(
              card: card,
              sourceIndex: index,
              dimmed: widget.draggingCardId == cardId,
              onOpenCard: widget.onOpenCard,
              onChangeCardColor: widget.onChangeCardColor,
              onMoveCardToBoard: widget.onMoveCardToBoard,
              onCopyCard: widget.onCopyCard,
              onDeleteCard: widget.onDeleteCard,
              onMoveCard: widget.onMoveCard,
              onHalfHoverChanged: _setHalfHover,
              onHalfAccepted: _clearHalfHovers,
              onDragStarted: widget.onCardDragStarted,
              onDragEnded: widget.onDragEnded,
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
    this.minHeight = _cardSlotExtent,
    this.alignHintTop = false,
    this.fillSlot = false,
    this.highlighted = false,
  });

  final Key slotKey;
  final int slotIndex;
  final UniqueId listId;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final double minHeight;
  final bool alignHintTop;
  final bool fillSlot;
  final bool highlighted;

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
          return _DropHint(
            visible: highlighted || candidate.isNotEmpty,
            alignTop: alignHintTop,
            fillSlot: fillSlot,
          );
        },
      ),
    );
  }
}

class _CardHalfTarget extends StatelessWidget {
  const new({
    required this.slotIndex,
    required this.hoverSource,
    required this.listId,
    required this.onHoverChanged,
    required this.onAccepted,
    required this.onMoveCard,
  });

  final int slotIndex;
  final String hoverSource;
  final UniqueId listId;
  final void Function(int slotIndex, String source, {required bool active})
  onHoverChanged;
  final VoidCallback onAccepted;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;

  @override
  Widget build(BuildContext context) {
    return DragTarget<CardDragData>(
      onWillAcceptWithDetails: (details) {
        final accept = !isNoOpDrop(
          slotIndex: slotIndex,
          sourceIndex: details.data.sourceIndex,
          sameContainer: details.data.sourceListId == listId,
        );
        onHoverChanged(slotIndex, hoverSource, active: accept);
        return accept;
      },
      onLeave: (_) => onHoverChanged(slotIndex, hoverSource, active: false),
      onAcceptWithDetails: (details) {
        onAccepted();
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
      builder: (context, candidate, rejected) => const SizedBox.expand(),
    );
  }
}

enum _CardAction { edit, changeColor, move, copy, delete }

class _CardItem extends StatelessWidget {
  const new({
    required this.card,
    required this.sourceIndex,
    required this.dimmed,
    required this.onOpenCard,
    required this.onChangeCardColor,
    required this.onMoveCardToBoard,
    required this.onCopyCard,
    required this.onDeleteCard,
    required this.onMoveCard,
    required this.onHalfHoverChanged,
    required this.onHalfAccepted,
    required this.onDragStarted,
    required this.onDragEnded,
  });

  final KanbanCard card;
  final int sourceIndex;
  final bool dimmed;
  final ValueChanged<KanbanCard> onOpenCard;
  final ValueChanged<KanbanCard> onChangeCardColor;
  final ValueChanged<KanbanCard> onMoveCardToBoard;
  final ValueChanged<KanbanCard> onCopyCard;
  final ValueChanged<KanbanCard> onDeleteCard;
  final void Function(UniqueId cardId, UniqueId targetListId, int targetIndex)
  onMoveCard;
  final void Function(int slotIndex, String source, {required bool active})
  onHalfHoverChanged;
  final VoidCallback onHalfAccepted;
  final ValueChanged<String> onDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    final cardId = card.id.getOrCrash();
    final description = card.description.getOrCrash();
    final colorHex = card.color?.getOrCrash();
    final colorScheme = Theme.of(context).colorScheme;

    final draggableBody = Draggable<CardDragData>(
      data: CardDragData(
        cardId: card.id,
        sourceListId: card.listId,
        sourceIndex: sourceIndex,
      ),
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _DragFeedback(
        label: card.title.getOrCrash(),
        width: _cardWidth,
      ),
      onDragStarted: () => onDragStarted(cardId),
      onDragEnd: (_) => onDragEnded(),
      child: InkWell(
        onTap: () => onOpenCard(card),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 40, 10),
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
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
                if (card.checklistProgress.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  CardChecklistBadge(
                    cardId: cardId,
                    progress: card.checklistProgress,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final innerStack = Stack(
      children: [
        draggableBody,
        Positioned(
          top: 4,
          right: 4,
          child: PopupMenuButton<_CardAction>(
            tooltip: 'Действия с карточкой',
            padding: EdgeInsets.zero,
            iconSize: 18,
            style: IconButton.styleFrom(
              minimumSize: const Size(32, 32),
              fixedSize: const Size(32, 32),
              padding: EdgeInsets.zero,
            ),
            onSelected: (action) {
              switch (action) {
                case _CardAction.edit:
                  onOpenCard(card);
                case _CardAction.changeColor:
                  onChangeCardColor(card);
                case _CardAction.move:
                  onMoveCardToBoard(card);
                case _CardAction.copy:
                  onCopyCard(card);
                case _CardAction.delete:
                  onDeleteCard(card);
              }
            },
            itemBuilder: (_) => [
              buildKanbanMenuItem(
                value: _CardAction.edit,
                icon: Icons.edit_outlined,
                label: 'Редактировать',
              ),
              buildKanbanMenuItem(
                value: _CardAction.changeColor,
                icon: Icons.palette_outlined,
                label: 'Изменить цвет',
              ),
              buildKanbanMenuItem(
                value: _CardAction.move,
                icon: Icons.drive_file_move_outlined,
                label: 'Переместить',
              ),
              buildKanbanMenuItem(
                value: _CardAction.copy,
                icon: Icons.copy_outlined,
                label: 'Копировать',
              ),
              buildKanbanMenuItem(
                value: _CardAction.delete,
                icon: Icons.delete_outline,
                label: 'Удалить',
              ),
            ],
          ),
        ),
      ],
    );

    final cardWidget = SizedBox(
      width: double.infinity,
      child: Card(
        key: ValueKey<String>(cardId),
        margin: EdgeInsets.zero,
        color: cardSurfaceColor(colorScheme, colorHex),
        shape: colorHex == null
            ? null
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: cardBorderColor(colorHex)),
              ),
        clipBehavior: Clip.antiAlias,
        child: colorHex == null
            ? innerStack
            : DecoratedBox(
                key: cardColorStripKey(cardId),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: colorFromBoardHex(colorHex),
                      width: 5,
                    ),
                  ),
                ),
                child: innerStack,
              ),
      ),
    );

    return Opacity(
      opacity: dimmed ? 0.4 : 1,
      child: Stack(
        children: [
          cardWidget,
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  child: _CardHalfTarget(
                    slotIndex: sourceIndex,
                    hoverSource: '${cardId}_top',
                    listId: card.listId,
                    onHoverChanged: onHalfHoverChanged,
                    onAccepted: onHalfAccepted,
                    onMoveCard: onMoveCard,
                  ),
                ),
                Expanded(
                  child: _CardHalfTarget(
                    slotIndex: sourceIndex + 1,
                    hoverSource: '${cardId}_bottom',
                    listId: card.listId,
                    onHoverChanged: onHalfHoverChanged,
                    onAccepted: onHalfAccepted,
                    onMoveCard: onMoveCard,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DragFeedback extends StatelessWidget {
  const new({required this.label, this.width});

  final String label;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: width ?? 0,
          maxWidth: width ?? _columnWidth,
        ),
        child: Padding(padding: const EdgeInsets.all(12), child: Text(label)),
      ),
    );
  }
}
