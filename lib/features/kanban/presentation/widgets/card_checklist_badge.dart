import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:flutter/material.dart';

/// Green background color matching `BoardColor.palette` when all checklist
/// items are completed.
const Color completedChecklistColor = Color(0xFF519839);

/// Compact progress pill shown at the bottom of a card tile when the card
/// has one or more checklist items (`2/5` or green `5/5`).
class CardChecklistBadge extends StatelessWidget {
  /// Hidden when [progress] has zero items.
  const new({required this.cardId, required this.progress, super.key});

  /// Identifier of the card owning this badge.
  final String cardId;

  /// Derived completion progress.
  final ChecklistProgress progress;

  @override
  Widget build(BuildContext context) {
    if (progress.isEmpty) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    final completed = progress.isCompleted;
    final background = completed
        ? completedChecklistColor
        : colorScheme.onSurface.withValues(alpha: 0.08);
    final foreground = completed ? Colors.white : colorScheme.onSurfaceVariant;

    return DecoratedBox(
      key: cardChecklistBadgeKey(cardId),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_box_outlined, size: 14, color: foreground),
            const SizedBox(width: 4),
            Text(
              progress.label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: foreground,
                fontWeight: completed ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared «Чек-лист» section header with optional counter and progress bar.
class ChecklistProgressHeader extends StatelessWidget {
  /// Renders the section title, counter [progressKey], and progress bar
  /// [progressBarKey] when [progress] is non-empty.
  const new({
    required this.progress,
    required this.progressKey,
    required this.progressBarKey,
    super.key,
  });

  /// Derived completion progress.
  final ChecklistProgress progress;

  /// Key attached to the `X/Y` counter text.
  final Key progressKey;

  /// Key attached to the [LinearProgressIndicator].
  final Key progressBarKey;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.checklist_outlined,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text('Чек-лист', style: textTheme.titleMedium),
            const Spacer(),
            if (progress.isNotEmpty)
              Text(
                progress.label,
                key: progressKey,
                style: textTheme.bodySmall?.copyWith(
                  color: progress.isCompleted
                      ? completedChecklistColor
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        if (progress.isNotEmpty) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              key: progressBarKey,
              value: progress.ratio,
              minHeight: 6,
              color: progress.isCompleted ? completedChecklistColor : null,
            ),
          ),
        ],
      ],
    );
  }
}
