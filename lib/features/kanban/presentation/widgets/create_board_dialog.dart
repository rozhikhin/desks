import 'dart:async';

import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;

/// AlertDialog «Создать доску».
///
/// Escape dismisses the route while idle. Enter submits the single-line title.
/// Pops with `true` when [onSubmit] succeeds.
class CreateBoardDialog extends StatefulWidget {
  /// Create-board dialog invoking [onSubmit] via a local [DialogActionCubit].
  const new({required this.onSubmit, super.key});

  /// Submits the entered title and selected palette hex color.
  final Future<Either<KanbanFailure, Object?>> Function({
    required String title,
    required String colorHex,
  })
  onSubmit;

  @override
  State<CreateBoardDialog> createState() => _CreateBoardDialogState();
}

class _CreateBoardDialogState extends State<CreateBoardDialog> {
  final _titleController = TextEditingController();
  String _colorHex = BoardColor.defaultHex;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(
      () => widget.onSubmit(title: _titleController.text, colorHex: _colorHex),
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
              title: const Text('Создать доску'),
              content: SingleChildScrollView(
                child: Column(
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
                    const SizedBox(height: 12),
                    const Text('Цвет'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in boardPalette)
                          Tooltip(
                            message: entry.label,
                            child: ChoiceChip(
                              label: Text(entry.label),
                              selected: _colorHex == entry.hex,
                              showCheckmark: false,
                              avatar: CircleAvatar(
                                backgroundColor: entry.color,
                                radius: 10,
                              ),
                              onSelected: state.isSubmitting
                                  ? null
                                  : (_) {
                                      setState(() => _colorHex = entry.hex);
                                    },
                            ),
                          ),
                      ],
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
