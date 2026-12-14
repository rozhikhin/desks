import 'dart:async';

import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_section.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:desks/features/kanban/presentation/widgets/card_form_dialog_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;

/// Dialog «Новая карточка».
///
/// Uses [Dialog] matching `EditCardDialog` with width capped at half the app
/// window and word wrapping across all fields. Includes a live draft
/// checklist persisted atomically on «Создать». Escape dismisses the route
/// while idle (or cancels an active inline checklist item edit first).
class CreateCardDialog extends StatefulWidget {
  /// New-card dialog invoking [onSubmit] via a local [DialogActionCubit].
  const new({required this.onSubmit, super.key});

  /// Called with raw title, description, and draft checklist items on submit.
  final Future<Either<KanbanFailure, Object?>> Function({
    required String title,
    required String description,
    List<ChecklistItemInput> checklistItems,
  })
  onSubmit;

  @override
  State<CreateCardDialog> createState() => _CreateCardDialogState();
}

class _CreateCardDialogState extends State<CreateCardDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final FocusNode _titleFocusNode = FocusNode(
    onKeyEvent: (_, event) => handleSingleLineEnterKeyEvent(
      event,
      controller: _titleController,
      onEnter: _descriptionFocusNode.requestFocus,
    ),
  );
  final _descriptionFocusNode = FocusNode();
  final _checklistSectionKey = GlobalKey<CardChecklistSectionState>();
  final CardChecklistCubit _checklistCubit = CardChecklistCubit.draft();

  @override
  void dispose() {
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
    final items = _checklistCubit.state.items;
    final checklistInput = items.isEmpty
        ? const <ChecklistItemInput>[]
        : <ChecklistItemInput>[
            for (final item in items)
              (title: item.title.getOrCrash(), isCompleted: item.isCompleted),
          ];
    final succeeded = await cubit.run(
      () => widget.onSubmit(
        title: _titleController.text,
        description: _descriptionController.text,
        checklistItems: checklistInput,
      ),
    );
    if (succeeded && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                dialogTitle: 'Новая карточка',
                titleController: _titleController,
                titleFocusNode: _titleFocusNode,
                descriptionController: _descriptionController,
                descriptionFocusNode: _descriptionFocusNode,
                checklistSectionKey: _checklistSectionKey,
                autofocusTitle: true,
                descriptionMaxLines: 5,
                isSubmitting: dialogState.isSubmitting,
                isChecklistMutating: checklistState.isMutating,
                cardFailure: dialogState.failure,
                actions: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: isBusy
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Отмена'),
                    ),
                    FilledButton(
                      onPressed: isBusy
                          ? null
                          : () => unawaited(_submit(context)),
                      child: dialogState.isSubmitting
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
          );
        },
      ),
    );
  }
}
