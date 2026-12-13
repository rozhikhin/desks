import 'dart:async';

import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Modal dialog for selecting a palette color (or resetting to none).
///
/// Escape dismisses while idle. Pops with `true` when [onSubmit] succeeds.
class ColorPickerDialog extends StatefulWidget {
  /// Preselects [initialColorHex]. When [allowReset] is `true`, includes a
  /// «Без цвета» chip yielding `null`.
  const new({
    required this.title,
    required this.initialColorHex,
    required this.allowReset,
    required this.onSubmit,
    super.key,
  });

  /// Dialog heading, e.g. «Цвет доски», «Цвет колонки», «Цвет карточки».
  final String title;

  /// Currently assigned uppercase `#RRGGBB` or `null` when uncolored.
  final String? initialColorHex;

  /// Whether «Без цвета» (`null`) is offered in the chip group.
  final bool allowReset;

  /// Persists the chosen color (`null` when reset) and returns any failure.
  final Future<Either<KanbanFailure, Unit>> Function(String? colorHex) onSubmit;

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late String? _colorHex = _resolveInitialColorHex();

  String? _resolveInitialColorHex() {
    final initial = widget.initialColorHex;
    if (initial != null && BoardColor.palette.contains(initial)) {
      return initial;
    }
    return widget.allowReset ? null : BoardColor.defaultHex;
  }

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(() => widget.onSubmit(_colorHex));
    if (succeeded && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasChanged = _colorHex != widget.initialColorHex;
    return BlocProvider(
      create: (_) => DialogActionCubit(),
      child: BlocBuilder<DialogActionCubit, DialogActionState>(
        builder: (context, state) {
          final failure = state.failure;
          return PopScope(
            canPop: !state.isSubmitting,
            child: AlertDialog(
              title: Text(widget.title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (widget.allowReset)
                          ChoiceChip(
                            label: const Text('Без цвета'),
                            selected: _colorHex == null,
                            showCheckmark: false,
                            avatar: CircleAvatar(
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                              radius: 10,
                              child: Icon(
                                Icons.format_color_reset,
                                size: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            onSelected: state.isSubmitting
                                ? null
                                : (_) {
                                    setState(() => _colorHex = null);
                                  },
                          ),
                        for (final entry in boardPalette)
                          ChoiceChip(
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
                      ],
                    ),
                    if (failure != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        mapKanbanFailureToMessage(failure),
                        style: TextStyle(color: colorScheme.error),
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
                  onPressed: state.isSubmitting || !hasChanged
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
