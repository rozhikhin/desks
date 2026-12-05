import 'package:flutter/material.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// AlertDialog «Переименовать доску».
///
/// Reused on `/boards` and `/boards/:boardId`. Escape dismisses the route.
/// Enter submits the single-line title unless a submission is in flight.
class RenameBoardDialog extends StatefulWidget {
  /// Prefills the title field with [initialTitle].
  const new({
    required this.initialTitle,
    required this.isSubmitting,
    required this.failure,
    required this.onSubmit,
    super.key,
  });

  /// Current board title shown when the dialog opens.
  final String initialTitle;

  /// Disables submission and shows a progress indicator while true.
  final bool isSubmitting;

  /// Validation or persistence failure shown inside the dialog.
  final KanbanFailure? failure;

  /// Called with the raw input text when submitted.
  final ValueChanged<String> onSubmit;

  @override
  State<RenameBoardDialog> createState() => _RenameBoardDialogState();
}

class _RenameBoardDialogState extends State<RenameBoardDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.initialTitle,
  );

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSubmitting) {
      return;
    }
    widget.onSubmit(_titleController.text);
  }

  @override
  Widget build(BuildContext context) {
    final failure = widget.failure;
    return AlertDialog(
      title: const Text('Переименовать доску'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _titleController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Название'),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          if (failure != null) ...[
            const SizedBox(height: 12),
            Text(
              mapKanbanFailureToMessage(failure),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: widget.isSubmitting ? null : _submit,
          child: widget.isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }
}
