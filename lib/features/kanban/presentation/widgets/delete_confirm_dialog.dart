import 'package:flutter/material.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// Shared destructive confirmation `AlertDialog` for boards, lists, and cards.
///
/// Escape and «Отмена» dismiss without deleting. «Удалить» is disabled with a
/// progress indicator while [isDeleting] is true.
class DeleteConfirmDialog extends StatelessWidget {
  /// Displays [title] and [message] verbatim from the OpenSpec requirements.
  const new({
    required this.title,
    required this.message,
    required this.isDeleting,
    required this.failure,
    required this.onConfirm,
    this.onCancel,
    super.key,
  });

  /// Dialog heading, e.g. «Удалить доску?».
  final String title;

  /// Irreversible-delete warning text from `openspec/specs/kanban/*.md`.
  final String message;

  /// Disables «Удалить» and shows a spinner while true.
  final bool isDeleting;

  /// Failure shown inside the dialog without dismissing it.
  final KanbanFailure? failure;

  /// Dispatches the delete action when confirmed.
  final VoidCallback onConfirm;

  /// Optional override for «Отмена» (defaults to popping the current route).
  final VoidCallback? onCancel;

  void _confirm() {
    if (isDeleting) {
      return;
    }
    onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentFailure = failure;
    return AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          if (currentFailure != null) ...[
            const SizedBox(height: 12),
            Text(
              mapKanbanFailureToMessage(currentFailure),
              style: TextStyle(color: colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: isDeleting ? null : _confirm,
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          child: isDeleting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Удалить'),
        ),
      ],
    );
  }
}
