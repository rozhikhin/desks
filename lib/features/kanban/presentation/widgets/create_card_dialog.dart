import 'dart:async';

import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;

/// AlertDialog «Новая карточка».
///
/// Escape dismisses the route while idle. Enter in the description inserts a
/// newline and does not submit. Pops with `true` when [onSubmit] succeeds.
class CreateCardDialog extends StatefulWidget {
  /// New-card dialog invoking [onSubmit] via a local [DialogActionCubit].
  const new({required this.onSubmit, super.key});

  /// Called with raw title and description when submitted.
  final Future<Either<KanbanFailure, Object?>> Function({
    required String title,
    required String description,
  })
  onSubmit;

  @override
  State<CreateCardDialog> createState() => _CreateCardDialogState();
}

class _CreateCardDialogState extends State<CreateCardDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(
      () => widget.onSubmit(
        title: _titleController.text,
        description: _descriptionController.text,
      ),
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
              title: const Text('Новая карточка'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _titleController,
                      autofocus: true,
                      decoration: const InputDecoration(labelText: 'Название'),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(labelText: 'Описание'),
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      minLines: 3,
                      maxLines: 5,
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
                      : const Text('Создать'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
