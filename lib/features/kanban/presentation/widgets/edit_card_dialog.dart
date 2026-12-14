import 'dart:async';

import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_section.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:desks/features/kanban/presentation/widgets/card_form_dialog_scaffold.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Dialog «Редактировать карточку».
///
/// Uses [Dialog] (not [AlertDialog]) per `openspec/specs/kanban/cards.md`,
/// with width capped at half the app window and word wrapping across fields.
/// Enter inside the description inserts a newline and does not submit.
/// Clicking «Удалить» opens a nested confirmation [AlertDialog].
/// Checklist actions persist immediately to SQLite and recalculate progress
/// on the fly inside the dialog and on the board tile.
class EditCardDialog extends StatefulWidget {
  /// Edit dialog prefilled with [card]'s current title, description, and
  /// checklist items.
  const new({
    required this.card,
    required this.onUpdate,
    required this.onDelete,
    required this.onAddChecklistItem,
    required this.onToggleChecklistItem,
    required this.onUpdateChecklistItemTitle,
    required this.onDeleteChecklistItem,
    required this.onReorderChecklistItem,
    this.cardStream,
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

  /// Adds a checklist item immediately.
  final AddChecklistItemCallback onAddChecklistItem;

  /// Toggles a checklist item's completion immediately.
  final ToggleChecklistItemCallback onToggleChecklistItem;

  /// Updates a checklist item's title immediately.
  final UpdateChecklistItemTitleCallback onUpdateChecklistItemTitle;

  /// Deletes a checklist item immediately.
  final DeleteChecklistItemCallback onDeleteChecklistItem;

  /// Reorders a checklist item immediately.
  final ReorderChecklistItemCallback onReorderChecklistItem;

  /// Optional live stream of updates for [card] from the open board.
  final Stream<KanbanCard?>? cardStream;

  @override
  State<EditCardDialog> createState() => _EditCardDialogState();
}

class _EditCardDialogState extends State<EditCardDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.card.title.getOrCrash(),
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.card.description.getOrCrash());
  late final FocusNode _titleFocusNode = FocusNode(
    onKeyEvent: (_, event) => handleSingleLineEnterKeyEvent(
      event,
      controller: _titleController,
      onEnter: _descriptionFocusNode.requestFocus,
    ),
  );
  final _descriptionFocusNode = FocusNode();
  final _checklistSectionKey = GlobalKey<CardChecklistSectionState>();
  late final CardChecklistCubit _checklistCubit = CardChecklistCubit(
    initialItems: widget.card.checklistItems,
    onAdd: widget.onAddChecklistItem,
    onToggle: widget.onToggleChecklistItem,
    onUpdateTitle: widget.onUpdateChecklistItemTitle,
    onDelete: widget.onDeleteChecklistItem,
    onReorder: widget.onReorderChecklistItem,
  );
  StreamSubscription<KanbanCard?>? _cardSubscription;

  @override
  void initState() {
    super.initState();
    _cardSubscription = widget.cardStream?.listen((updated) {
      if (updated != null && mounted) {
        _checklistCubit.syncItems(updated.checklistItems);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_cardSubscription?.cancel());
    unawaited(_checklistCubit.close());
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final section = _checklistSectionKey.currentState;
    if (section != null) {
      final committed = await section.commitPendingInlineEdit();
      if (!committed || !context.mounted) {
        return;
      }
    }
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
    if (cubit.state.isSubmitting || _checklistCubit.state.isMutating) {
      return;
    }
    final deleted = await showDeleteCardDialog(
      context,
      onConfirm: widget.onDelete,
    );
    if ((deleted ?? false) && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => DialogActionCubit()),
        BlocProvider.value(value: _checklistCubit),
      ],
      child: BlocBuilder<DialogActionCubit, DialogActionState>(
        builder: (context, dialogState) {
          return BlocBuilder<CardChecklistCubit, CardChecklistState>(
            builder: (context, checklistState) {
              final isBusy =
                  dialogState.isSubmitting || checklistState.isMutating;

              return CardFormDialogScaffold(
                dialogTitle: 'Редактировать карточку',
                titleController: _titleController,
                titleFocusNode: _titleFocusNode,
                descriptionController: _descriptionController,
                descriptionFocusNode: _descriptionFocusNode,
                checklistSectionKey: _checklistSectionKey,
                autofocusTitle: false,
                descriptionMaxLines: 6,
                isSubmitting: dialogState.isSubmitting,
                isChecklistMutating: checklistState.isMutating,
                cardFailure: dialogState.failure,
                actions: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: isBusy
                          ? null
                          : () => unawaited(_openDeleteConfirm(context)),
                      style: TextButton.styleFrom(
                        foregroundColor: colorScheme.error,
                      ),
                      child: const Text('Удалить'),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: isBusy
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: const Text('Отмена'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: isBusy
                              ? null
                              : () => unawaited(_submit(context)),
                          child: dialogState.isSubmitting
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
              );
            },
          );
        },
      ),
    );
  }
}
