import 'dart:async';

import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/delete_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Dialog «Редактировать карточку».
///
/// Uses [Dialog] (not [AlertDialog]) per `openspec/specs/kanban/cards.md`.
/// Enter inside the description inserts a newline and does not submit.
/// Clicking «Удалить» opens a nested confirmation [AlertDialog].
class EditCardDialog extends StatefulWidget {
  /// Edit dialog prefilled with [card]'s current title and description.
  const new({
    required this.card,
    required this.onUpdate,
    required this.onDelete,
    super.key,
  });

  /// Card being edited or deleted.
  final KanbanCard card;

  /// Saves edits to the card's title and description.
  final Future<Either<KanbanFailure, Unit>> Function({
    required String title,
    required String description,
  })
  onUpdate;

  /// Deletes the card after nested confirmation.
  final Future<Either<KanbanFailure, Unit>> Function() onDelete;

  @override
  State<EditCardDialog> createState() => _EditCardDialogState();
}

class _EditCardDialogState extends State<EditCardDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.card.title.getOrCrash(),
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.card.description.getOrCrash());

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(
      () => widget.onUpdate(
        title: _titleController.text,
        description: _descriptionController.text,
      ),
    );
    if (succeeded && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openDeleteConfirm(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    if (cubit.state.isSubmitting) {
      return;
    }
    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteConfirmDialog(
        title: 'Удалить карточку?',
        message: 'Карточка будет удалена без возможности восстановления.',
        onConfirm: widget.onDelete,
      ),
    );
    if ((deleted ?? false) && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return BlocProvider(
      create: (_) => DialogActionCubit(),
      child: BlocBuilder<DialogActionCubit, DialogActionState>(
        builder: (context, state) {
          final failure = state.failure;
          return PopScope(
            canPop: !state.isSubmitting,
            child: Dialog(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Редактировать карточку',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Название',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _descriptionController,
                          decoration: const InputDecoration(
                            labelText: 'Описание',
                          ),
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          minLines: 4,
                          maxLines: 8,
                        ),
                        if (failure != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            mapKanbanFailureToMessage(failure),
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            TextButton(
                              onPressed: state.isSubmitting
                                  ? null
                                  : () =>
                                        unawaited(_openDeleteConfirm(context)),
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.error,
                              ),
                              child: const Text('Удалить'),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              child: const Text('Отмена'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => unawaited(_submit(context)),
                              child: state.isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Сохранить'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
