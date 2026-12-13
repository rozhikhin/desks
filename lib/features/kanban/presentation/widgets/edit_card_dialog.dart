import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Dialog «Редактировать карточку».
///
/// Uses [Dialog] (not [AlertDialog]) per `openspec/specs/kanban/cards.md`.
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
  final TextEditingController _newItemController = TextEditingController();
  final TextEditingController _editItemController = TextEditingController();
  final FocusNode _newItemFocusNode = FocusNode();
  final FocusNode _editItemFocusNode = FocusNode();
  late final CardChecklistCubit _checklistCubit = CardChecklistCubit(
    initialItems: widget.card.checklistItems,
    onAdd: widget.onAddChecklistItem,
    onToggle: widget.onToggleChecklistItem,
    onUpdateTitle: widget.onUpdateChecklistItemTitle,
    onDelete: widget.onDeleteChecklistItem,
  );
  StreamSubscription<KanbanCard?>? _cardSubscription;
  UniqueId? _editingItemId;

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
    _newItemController.dispose();
    _editItemController.dispose();
    _newItemFocusNode.dispose();
    _editItemFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final editingId = _editingItemId;
    if (editingId != null) {
      ChecklistItem? current;
      for (final item in _checklistCubit.state.items) {
        if (item.id == editingId) {
          current = item;
          break;
        }
      }
      if (current == null ||
          _editItemController.text == current.title.getOrCrash()) {
        _cancelInlineEdit();
      } else {
        final saved = await _saveInlineEdit(editingId);
        if (!saved || !context.mounted) {
          return;
        }
      }
    }
    if (!context.mounted) {
      return;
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

  Future<void> _addItem() async {
    final succeeded = await _checklistCubit.addItem(_newItemController.text);
    if (succeeded && mounted) {
      _newItemController.clear();
      _newItemFocusNode.requestFocus();
    }
  }

  void _startInlineEdit(ChecklistItem item) {
    _checklistCubit.clearFailure();
    setState(() {
      _editingItemId = item.id;
      _editItemController.text = item.title.getOrCrash();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingItemId == item.id) {
        _editItemFocusNode.requestFocus();
      }
    });
  }

  void _cancelInlineEdit() {
    if (_editingItemId == null) {
      return;
    }
    _checklistCubit.clearFailure();
    setState(() {
      _editingItemId = null;
      _editItemController.clear();
    });
  }

  Future<bool> _saveInlineEdit(UniqueId itemId) async {
    final succeeded = await _checklistCubit.updateItemTitle(
      itemId,
      _editItemController.text,
    );
    if (!mounted) {
      return succeeded;
    }
    if (succeeded) {
      setState(() {
        _editingItemId = null;
        _editItemController.clear();
      });
    } else if (_editingItemId == itemId) {
      _editItemFocusNode.requestFocus();
    }
    return succeeded;
  }

  Future<void> _deleteItem(UniqueId itemId) async {
    final succeeded = await _checklistCubit.deleteItem(itemId);
    if (succeeded && mounted && _editingItemId == itemId) {
      setState(() {
        _editingItemId = null;
        _editItemController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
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
              final cardFailure = dialogState.failure;
              final checklistFailure = checklistState.failure;
              return PopScope(
                canPop: !isBusy && _editingItemId == null,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop && !isBusy && _editingItemId != null) {
                    _cancelInlineEdit();
                  }
                },
                child: Dialog(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Редактировать карточку',
                              style: textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _titleController,
                              enabled: !dialogState.isSubmitting,
                              readOnly: checklistState.isMutating,
                              decoration: const InputDecoration(
                                labelText: 'Название',
                              ),
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _descriptionController,
                              enabled: !dialogState.isSubmitting,
                              readOnly: checklistState.isMutating,
                              decoration: const InputDecoration(
                                labelText: 'Описание',
                              ),
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              minLines: 3,
                              maxLines: 6,
                            ),
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            ChecklistProgressHeader(
                              progress: checklistState.progress,
                              progressKey: const Key(
                                'dialog-checklist-progress',
                              ),
                              progressBarKey: const Key(
                                'dialog-checklist-progress-bar',
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final item in checklistState.items)
                              _ChecklistItemRow(
                                key: ValueKey<String>(
                                  'checklist-item-${item.id.getOrCrash()}',
                                ),
                                item: item,
                                isEditing: _editingItemId == item.id,
                                isCardSubmitting: dialogState.isSubmitting,
                                isChecklistMutating: checklistState.isMutating,
                                editController: _editItemController,
                                editFocusNode: _editItemFocusNode,
                                onToggle: (checked) => unawaited(
                                  _checklistCubit.toggleItem(
                                    item.id,
                                    isCompleted: checked,
                                  ),
                                ),
                                onStartEdit: () => _startInlineEdit(item),
                                onSaveEdit: () =>
                                    unawaited(_saveInlineEdit(item.id)),
                                onCancelEdit: _cancelInlineEdit,
                                onDelete: () => unawaited(_deleteItem(item.id)),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    key: const Key('checklist-add-field'),
                                    controller: _newItemController,
                                    focusNode: _newItemFocusNode,
                                    enabled: !dialogState.isSubmitting,
                                    readOnly: checklistState.isMutating,
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onSubmitted: isBusy
                                        ? null
                                        : (_) => unawaited(_addItem()),
                                    decoration: const InputDecoration(
                                      hintText: 'Добавить пункт...',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  key: const Key('checklist-add-button'),
                                  onPressed: isBusy
                                      ? null
                                      : () => unawaited(_addItem()),
                                  child: const Text('Добавить'),
                                ),
                              ],
                            ),
                            if (checklistFailure != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                mapKanbanFailureToMessage(checklistFailure),
                                key: const Key('checklist-error-text'),
                                style: TextStyle(color: colorScheme.error),
                              ),
                            ],
                            if (cardFailure != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                mapKanbanFailureToMessage(cardFailure),
                                style: TextStyle(color: colorScheme.error),
                              ),
                            ],
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: isBusy
                                      ? null
                                      : () => unawaited(
                                          _openDeleteConfirm(context),
                                        ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                  ),
                                  child: const Text('Удалить'),
                                ),
                                const Spacer(),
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
                      ),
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

class _ChecklistItemRow extends StatelessWidget {
  const new({
    required this.item,
    required this.isEditing,
    required this.isCardSubmitting,
    required this.isChecklistMutating,
    required this.editController,
    required this.editFocusNode,
    required this.onToggle,
    required this.onStartEdit,
    required this.onSaveEdit,
    required this.onCancelEdit,
    required this.onDelete,
    super.key,
  });

  final ChecklistItem item;
  final bool isEditing;
  final bool isCardSubmitting;
  final bool isChecklistMutating;
  final TextEditingController editController;
  final FocusNode editFocusNode;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStartEdit;
  final VoidCallback onSaveEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isBusy = isCardSubmitting || isChecklistMutating;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (isEditing) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Focus(
                onKeyEvent: (_, event) {
                  if (event is KeyDownEvent &&
                      event.logicalKey == LogicalKeyboardKey.escape) {
                    if (!isBusy) {
                      onCancelEdit();
                    }
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: TextField(
                  key: const Key('checklist-item-edit-field'),
                  controller: editController,
                  focusNode: editFocusNode,
                  autofocus: true,
                  enabled: !isCardSubmitting,
                  readOnly: isChecklistMutating,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: () {},
                  onSubmitted: isBusy ? null : (_) => onSaveEdit(),
                  decoration: const InputDecoration(isDense: true),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Сохранить пункт',
              icon: const Icon(Icons.check, size: 18),
              onPressed: isBusy ? null : onSaveEdit,
            ),
            IconButton(
              tooltip: 'Отменить редактирование',
              icon: const Icon(Icons.close, size: 18),
              onPressed: isBusy ? null : onCancelEdit,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Checkbox(
            value: item.isCompleted,
            onChanged: isBusy ? null : (checked) => onToggle(checked ?? false),
          ),
          Expanded(
            child: InkWell(
              onTap: isBusy ? null : () => onToggle(!item.isCompleted),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  item.title.getOrCrash(),
                  style: item.isCompleted
                      ? textTheme.bodyMedium?.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: colorScheme.onSurfaceVariant,
                        )
                      : textTheme.bodyMedium,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Редактировать пункт',
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: isBusy ? null : onStartEdit,
          ),
          IconButton(
            tooltip: 'Удалить пункт',
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: isBusy ? null : onDelete,
          ),
        ],
      ),
    );
  }
}
