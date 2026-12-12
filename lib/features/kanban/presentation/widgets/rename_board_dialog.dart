import 'dart:async';

import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// AlertDialog «Переименовать доску».
///
/// Reused on `/boards` and `/boards/:boardId`. Escape dismisses the route while
/// idle. Enter submits the single-line title unless a submission is in flight.
class RenameBoardDialog extends StatefulWidget {
  /// Prefills the title field with [initialTitle].
  const new({required this.initialTitle, required this.onSubmit, super.key});

  /// Current board title shown when the dialog opens.
  final String initialTitle;

  /// Called with the raw input text when submitted.
  final Future<Either<KanbanFailure, Unit>> Function(String title) onSubmit;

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

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(
      () => widget.onSubmit(_titleController.text),
    );
    if (succeeded && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DialogActionCubit(),
      child: BlocBuilder<DialogActionCubit, DialogActionState>(
        builder: (context, state) {
          final failure = state.failure;
          return PopScope(
            canPop: !state.isSubmitting,
            child: AlertDialog(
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
                    onSubmitted: (_) => unawaited(_submit(context)),
                  ),
                  if (failure != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      mapKanbanFailureToMessage(failure),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Отмена'),
                ),
                FilledButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => unawaited(_submit(context)),
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Сохранить'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
