import 'dart:async';

import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Shared destructive confirmation `AlertDialog` for boards, lists, and cards.
///
/// Escape and «Отмена» dismiss without deleting while idle. «Удалить» and
/// dismissal are disabled with a progress indicator while submitting.
class DeleteConfirmDialog extends StatelessWidget {
  /// Displays [title] and [message] verbatim from the OpenSpec requirements.
  const new({
    required this.title,
    required this.message,
    required this.onConfirm,
    this.onCancel,
    super.key,
  });

  /// Dialog heading, e.g. «Удалить доску?».
  final String title;

  /// Irreversible-delete warning text from `openspec/specs/kanban/*.md`.
  final String message;

  /// Dispatches the delete action when confirmed.
  final Future<Either<KanbanFailure, Unit>> Function() onConfirm;

  /// Optional override for «Отмена» (defaults to popping `false`).
  final VoidCallback? onCancel;

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(onConfirm);
    if (succeeded && context.mounted) {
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
          final currentFailure = state.failure;
          return PopScope(
            canPop: !state.isSubmitting,
            child: AlertDialog(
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
                  onPressed: state.isSubmitting
                      ? null
                      : (onCancel ?? () => Navigator.of(context).pop(false)),
                  child: const Text('Отмена'),
                ),
                FilledButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => unawaited(_confirm(context)),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  ),
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Удалить'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
