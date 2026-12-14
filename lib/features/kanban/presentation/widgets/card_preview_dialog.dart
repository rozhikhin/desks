import 'dart:math' as math;

import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:flutter/material.dart';

/// Read-only card preview dialog opened from the virtual «Сегодня» board.
///
/// Allows reading full descriptions and navigating to the source board without
/// exposing edit, reorder, or delete actions. Width is capped at half the app
/// window with word wrapping across title, description, and checklist items.
class CardPreviewDialog extends StatelessWidget {
  /// [card] and [sourceBoard] supply the card details and origin board.
  const new({
    required this.card,
    required this.sourceBoard,
    required this.onOpenSourceBoard,
    super.key,
  });

  /// Card being inspected.
  final KanbanCard card;

  /// Real user board where [card] lives.
  final Board sourceBoard;

  /// Invoked when the user chooses «Перейти к доске».
  final VoidCallback onOpenSourceBoard;

  @override
  Widget build(BuildContext context) {
    final description = card.description.getOrCrash();
    final progress = card.checklistProgress;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final boardColor = colorFromBoardHex(sourceBoard.color.getOrCrash());
    final maxWidth = cardDialogMaxWidth(context);

    return AlertDialog(
      insetPadding: cardDialogInsetPadding,
      constraints: BoxConstraints(
        minWidth: math.min(280, maxWidth),
        maxWidth: maxWidth,
      ),
      actionsOverflowButtonSpacing: 8,
      title: Text(card.title.getOrCrash(), softWrap: true),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: boardColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Доска: ${sourceBoard.title.getOrCrash()}',
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (description.isEmpty)
                Text(
                  'Без описания',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else
                SelectableText(description, style: textTheme.bodyLarge),
              if (card.checklistItems.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                ChecklistProgressHeader(
                  progress: progress,
                  progressKey: const Key('preview-checklist-progress'),
                  progressBarKey: const Key('preview-checklist-progress-bar'),
                ),
                const SizedBox(height: 6),
                for (final item in card.checklistItems)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            item.isCompleted
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 16,
                            color: item.isCompleted
                                ? completedChecklistColor
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.title.getOrCrash(),
                            softWrap: true,
                            style: item.isCompleted
                                ? textTheme.bodyMedium?.copyWith(
                                    decoration: TextDecoration.lineThrough,
                                    color: colorScheme.onSurfaceVariant,
                                  )
                                : textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onOpenSourceBoard();
          },
          child: const Text('Перейти к доске'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }
}
