import 'dart:ui' show PointerDeviceKind;

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:flutter/material.dart';

const _columnWidth = 280.0;
const _columnSpacing = 16.0;

const _scrollDragDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.unknown,
  PointerDeviceKind.mouse,
};

/// Read-only columns view for the virtual «Сегодня» board (`/boards/today`).
///
/// Each column represents a real user board that has at least one card in
/// «В работе». Drag-and-drop, creation buttons, and context menus are disabled.
class TodayBoardColumns extends StatefulWidget {
  /// [columns] are ordered by source board `position ASC, id ASC`.
  const new({
    required this.columns,
    required this.onOpenSourceBoard,
    required this.onOpenCard,
    super.key,
  });

  /// Non-empty source board columns with in-progress cards.
  final List<TodayBoardColumn> columns;

  /// Navigates to the source user board when a column header is tapped.
  final ValueChanged<UniqueId> onOpenSourceBoard;

  /// Opens the read-only card preview dialog.
  final void Function(Board sourceBoard, KanbanCard card) onOpenCard;

  @override
  State<TodayBoardColumns> createState() => _TodayBoardColumnsState();
}

class _TodayBoardColumnsState extends State<TodayBoardColumns> {
  final ScrollController _horizontal = ScrollController();
  final Map<String, ScrollController> _verticalControllers =
      <String, ScrollController>{};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(TodayBoardColumns oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  @override
  void dispose() {
    _horizontal.dispose();
    for (final controller in _verticalControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncControllers() {
    final live = <String>{
      for (final col in widget.columns) col.board.id.getOrCrash(),
    };
    for (final id in _verticalControllers.keys.toList()) {
      if (live.contains(id)) {
        continue;
      }
      final controller = _verticalControllers.remove(id)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    }
    for (final id in live) {
      _verticalControllers.putIfAbsent(id, ScrollController.new);
    }
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context)
        .copyWith(dragDevices: _scrollDragDevices);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ScrollConfiguration(
        behavior: behavior,
        child: Scrollbar(
          controller: _horizontal,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widget.columns.length; i++) ...[
                  if (i > 0) const SizedBox(width: _columnSpacing),
                  SizedBox(
                    width: _columnWidth,
                    child: _TodayColumn(
                      column: widget.columns[i],
                      controller:
                          _verticalControllers[widget.columns[i].board.id
                              .getOrCrash()]!,
                      onOpenSourceBoard: widget.onOpenSourceBoard,
                      onOpenCard: widget.onOpenCard,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayColumn extends StatelessWidget {
  const new({
    required this.column,
    required this.controller,
    required this.onOpenSourceBoard,
    required this.onOpenCard,
  });

  final TodayBoardColumn column;
  final ScrollController controller;
  final ValueChanged<UniqueId> onOpenSourceBoard;
  final void Function(Board sourceBoard, KanbanCard card) onOpenCard;

  @override
  Widget build(BuildContext context) {
    final board = column.board;
    final boardId = board.id.getOrCrash();
    final boardColorHex = board.color.getOrCrash();
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      key: ValueKey<String>('today-column-$boardId'),
      color: columnSurfaceColor(colorScheme, boardColorHex),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            key: columnColorStripKey(boardId),
            height: 5,
            width: double.infinity,
            child: ColoredBox(color: colorFromBoardHex(boardColorHex)),
          ),
          Tooltip(
            message: 'Открыть доску',
            child: InkWell(
              onTap: () => onOpenSourceBoard(board.id),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        board.title.getOrCrash(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.open_in_new,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Scrollbar(
              controller: controller,
              thumbVisibility: true,
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                itemCount: column.cards.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final card = column.cards[index];
                  return _TodayCardItem(
                    card: card,
                    onTap: () => onOpenCard(board, card),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayCardItem extends StatelessWidget {
  const new({required this.card, required this.onTap});

  final KanbanCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardId = card.id.getOrCrash();
    final description = card.description.getOrCrash();
    final colorHex = card.color?.getOrCrash();
    final colorScheme = Theme.of(context).colorScheme;

    final content = InkWell(
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
    );

    return SizedBox(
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
            ? content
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
                child: content,
              ),
      ),
    );
  }
}
