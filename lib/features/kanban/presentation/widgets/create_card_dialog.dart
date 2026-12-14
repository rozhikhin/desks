import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_section.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;

const _dialogScrollDragDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.unknown,
};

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
      onEnter: _descriptionFocusNode.requestFocus,
    ),
  );
  final _descriptionFocusNode = FocusNode();
  final _checklistSectionKey = GlobalKey<CardChecklistSectionState>();
  final CardChecklistCubit _checklistCubit = CardChecklistCubit.draft();
  var _isEditingChecklistItem = false;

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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxWidth = cardDialogMaxWidth(context);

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
              final failure = dialogState.failure;
              final scrollBehavior = ScrollConfiguration.of(context)
                  .copyWith(dragDevices: _dialogScrollDragDevices);

              return PopScope(
                canPop: !isBusy && !_isEditingChecklistItem,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop && !isBusy && _isEditingChecklistItem) {
                    _checklistSectionKey.currentState?.cancelInlineEdit();
                  }
                },
                child: Dialog(
                  insetPadding: cardDialogInsetPadding,
                  constraints: BoxConstraints(
                    minWidth: math.min(280, maxWidth),
                    maxWidth: maxWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Новая карточка',
                          style: textTheme.headlineSmall,
                          softWrap: true,
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: ScrollConfiguration(
                            behavior: scrollBehavior,
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _titleController,
                                    focusNode: _titleFocusNode,
                                    autofocus: true,
                                    enabled: !dialogState.isSubmitting,
                                    readOnly: checklistState.isMutating,
                                    decoration: const InputDecoration(
                                      labelText: 'Название',
                                    ),
                                    keyboardType: TextInputType.text,
                                    textInputAction: TextInputAction.next,
                                    minLines: 1,
                                    maxLines: 3,
                                    inputFormatters: [
                                      singleLineNoNewlineFormatter,
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _descriptionController,
                                    focusNode: _descriptionFocusNode,
                                    enabled: !dialogState.isSubmitting,
                                    readOnly: checklistState.isMutating,
                                    decoration: const InputDecoration(
                                      labelText: 'Описание',
                                    ),
                                    keyboardType: TextInputType.multiline,
                                    textInputAction: TextInputAction.newline,
                                    minLines: 3,
                                    maxLines: 5,
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(height: 1),
                                  const SizedBox(height: 12),
                                  CardChecklistSection(
                                    key: _checklistSectionKey,
                                    isCardSubmitting: dialogState.isSubmitting,
                                    onEditingChanged: (editing) {
                                      if (_isEditingChecklistItem != editing) {
                                        setState(() {
                                          _isEditingChecklistItem = editing;
                                        });
                                      }
                                    },
                                  ),
                                  if (failure != null) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      mapKanbanFailureToMessage(failure),
                                      style: TextStyle(
                                        color: colorScheme.error,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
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
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Создать'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
