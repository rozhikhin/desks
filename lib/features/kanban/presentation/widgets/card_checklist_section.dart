import 'dart:async';
import 'dart:math' as math;

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/presentation/cubit/card_checklist_cubit.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_badge.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _slotHeight = 2.0;
const _trailingSlotHeight = 6.0;
const _compactCheckboxDensity = VisualDensity(horizontal: -4, vertical: -4);

/// Reusable compact checklist section with progress bar, inline editing,
/// soft-wrapping text fields, and mouse drag-and-drop reordering.
class CardChecklistSection extends StatefulWidget {
  /// Reads [CardChecklistCubit] from context.
  const new({
    required this.isCardSubmitting,
    required this.onEditingChanged,
    this.onDragActiveChanged,
    super.key,
  });

  /// Whether the enclosing card dialog is currently submitting.
  final bool isCardSubmitting;

  /// Notifies the enclosing dialog when inline editing starts or ends.
  final ValueChanged<bool> onEditingChanged;

  /// Notifies the enclosing dialog when a checklist item drag starts or ends.
  final ValueChanged<bool>? onDragActiveChanged;

  @override
  State<CardChecklistSection> createState() => CardChecklistSectionState();
}

/// Public state allowing enclosing card dialogs to check/commit/cancel active
/// inline item edits on `Escape` or card submit.
class CardChecklistSectionState extends State<CardChecklistSection> {
  final TextEditingController _newItemController = TextEditingController();
  final TextEditingController _editItemController = TextEditingController();
  late final FocusNode _newItemFocusNode = FocusNode(
    onKeyEvent: (_, event) => handleSingleLineEnterKeyEvent(
      event,
      controller: _newItemController,
      onEnter: () {
        final cubit = context.read<CardChecklistCubit>();
        if (!widget.isCardSubmitting && !cubit.state.isMutating) {
          unawaited(_addItem());
        }
      },
    ),
  );
  late final FocusNode _editItemFocusNode = FocusNode(
    onKeyEvent: (_, event) {
      final cubit = context.read<CardChecklistCubit>();
      final isBusy = widget.isCardSubmitting || cubit.state.isMutating;
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.escape) {
        if (!isBusy) {
          cancelInlineEdit();
        }
        return KeyEventResult.handled;
      }
      return handleSingleLineEnterKeyEvent(
        event,
        controller: _editItemController,
        onEnter: () {
          final id = _editingItemId;
          if (!isBusy && id != null) {
            unawaited(_saveInlineEdit(id));
          }
        },
      );
    },
  );
  UniqueId? _editingItemId;
  String? _draggingItemId;
  final Set<_HalfHoverEntry> _hoveredHalfTargets = <_HalfHoverEntry>{};

  /// Whether an existing checklist item is currently being inline-edited.
  bool get isEditingItem => _editingItemId != null;

  @override
  void dispose() {
    if (_draggingItemId != null) {
      widget.onDragActiveChanged?.call(false);
    }
    _newItemController.dispose();
    _editItemController.dispose();
    _newItemFocusNode.dispose();
    _editItemFocusNode.dispose();
    super.dispose();
  }

  /// Cancels any active inline edit without closing the parent dialog.
  void cancelInlineEdit() {
    if (_editingItemId == null) {
      return;
    }
    context.read<CardChecklistCubit>().clearFailure();
    setState(() {
      _editingItemId = null;
      _editItemController.clear();
    });
    widget.onEditingChanged(false);
  }

  /// Commits a modified inline edit before the parent card is submitted.
  ///
  /// Returns `false` if validation or persistence failed so the parent stays
  /// open. Cancels automatically when the title was not modified.
  Future<bool> commitPendingInlineEdit() {
    final editingId = _editingItemId;
    if (editingId == null) {
      return Future<bool>.syncValue(true);
    }
    final items = context.read<CardChecklistCubit>().state.items;
    ChecklistItem? current;
    for (final item in items) {
      if (item.id == editingId) {
        current = item;
        break;
      }
    }
    if (current == null ||
        _editItemController.text == current.title.getOrCrash()) {
      cancelInlineEdit();
      return Future<bool>.syncValue(true);
    }
    return _saveInlineEdit(editingId);
  }

  Future<void> _addItem() async {
    final cubit = context.read<CardChecklistCubit>();
    final succeeded = await cubit.addItem(_newItemController.text);
    if (succeeded && mounted) {
      _newItemController.clear();
      _newItemFocusNode.requestFocus();
    }
  }

  void _startInlineEdit(ChecklistItem item) {
    _endDrag();
    context.read<CardChecklistCubit>().clearFailure();
    setState(() {
      _editingItemId = item.id;
      _editItemController.text = item.title.getOrCrash();
    });
    widget.onEditingChanged(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingItemId == item.id) {
        _editItemFocusNode.requestFocus();
      }
    });
  }

  Future<bool> _saveInlineEdit(UniqueId itemId) async {
    final cubit = context.read<CardChecklistCubit>();
    final succeeded = await cubit.updateItemTitle(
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
      widget.onEditingChanged(false);
    } else if (_editingItemId == itemId) {
      _editItemFocusNode.requestFocus();
    }
    return succeeded;
  }

  Future<void> _deleteItem(UniqueId itemId) async {
    final cubit = context.read<CardChecklistCubit>();
    final succeeded = await cubit.deleteItem(itemId);
    if (succeeded && mounted && _editingItemId == itemId) {
      setState(() {
        _editingItemId = null;
        _editItemController.clear();
      });
      widget.onEditingChanged(false);
    }
  }

  void _beginDrag(String itemId) {
    if (!mounted) {
      return;
    }
    final wasDragging = _draggingItemId != null;
    setState(() {
      _draggingItemId = itemId;
      _hoveredHalfTargets.clear();
    });
    if (!wasDragging) {
      widget.onDragActiveChanged?.call(true);
    }
  }

  void _endDrag() {
    if (!mounted) {
      return;
    }
    if (_draggingItemId == null && _hoveredHalfTargets.isEmpty) {
      return;
    }
    final wasDragging = _draggingItemId != null;
    setState(() {
      _draggingItemId = null;
      _hoveredHalfTargets.clear();
    });
    if (wasDragging) {
      widget.onDragActiveChanged?.call(false);
    }
  }

  void _setHalfHover(int slotIndex, String source, {required bool active}) {
    if (!mounted) {
      return;
    }
    final entry = (slotIndex: slotIndex, source: source);
    final changed = active
        ? _hoveredHalfTargets.add(entry)
        : _hoveredHalfTargets.remove(entry);
    if (changed) {
      setState(() {});
    }
  }

  bool _isSlotHighlighted(int slotIndex) {
    for (final entry in _hoveredHalfTargets) {
      if (entry.slotIndex == slotIndex) {
        return true;
      }
    }
    return false;
  }

  void _handleReorder(UniqueId itemId, int targetIndex) {
    _endDrag();
    final cubit = context.read<CardChecklistCubit>();
    unawaited(cubit.reorderItem(itemId, targetIndex));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final feedbackMaxWidth = math.max<double>(
      180,
      cardDialogMaxWidth(context) - 88,
    );

    return BlocBuilder<CardChecklistCubit, CardChecklistState>(
      builder: (context, checklistState) {
        final cubit = context.read<CardChecklistCubit>();
        final isBusy = widget.isCardSubmitting || checklistState.isMutating;
        final canDrag =
            !isBusy &&
            _editingItemId == null &&
            checklistState.items.length >= 2;
        final checklistFailure = checklistState.failure;
        final items = checklistState.items;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChecklistProgressHeader(
              progress: checklistState.progress,
              progressKey: const Key('dialog-checklist-progress'),
              progressBarKey: const Key('dialog-checklist-progress-bar'),
            ),
            const SizedBox(height: 4),
            for (var index = 0; index < items.length; index++) ...[
              _ChecklistSlot(
                slotKey: checklistItemSlotKey(index),
                slotIndex: index,
                height: _slotHeight,
                highlighted: _isSlotHighlighted(index),
                onReorder: _handleReorder,
              ),
              _ChecklistItemRow(
                key: ValueKey<String>(
                  'checklist-item-${items[index].id.getOrCrash()}',
                ),
                item: items[index],
                sourceIndex: index,
                isEditing: _editingItemId == items[index].id,
                isCardSubmitting: widget.isCardSubmitting,
                isChecklistMutating: checklistState.isMutating,
                canDrag: canDrag,
                isDragging: _draggingItemId == items[index].id.getOrCrash(),
                isAnyDragging: _draggingItemId != null,
                feedbackMaxWidth: feedbackMaxWidth,
                editController: _editItemController,
                editFocusNode: _editItemFocusNode,
                onToggle: (checked) => unawaited(
                  cubit.toggleItem(items[index].id, isCompleted: checked),
                ),
                onStartEdit: () => _startInlineEdit(items[index]),
                onSaveEdit: () => unawaited(_saveInlineEdit(items[index].id)),
                onCancelEdit: cancelInlineEdit,
                onDelete: () => unawaited(_deleteItem(items[index].id)),
                onDragStarted: _beginDrag,
                onDragEnded: _endDrag,
                onHalfHoverChanged: _setHalfHover,
                onReorder: _handleReorder,
              ),
            ],
            if (items.isNotEmpty)
              _ChecklistSlot(
                slotKey: checklistItemSlotKey(items.length),
                slotIndex: items.length,
                height: _trailingSlotHeight,
                alignHintTop: true,
                highlighted: _isSlotHighlighted(items.length),
                onReorder: _handleReorder,
              ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('checklist-add-field'),
                    controller: _newItemController,
                    focusNode: _newItemFocusNode,
                    enabled: !widget.isCardSubmitting,
                    readOnly: checklistState.isMutating,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    minLines: 1,
                    maxLines: 4,
                    inputFormatters: [singleLineNoNewlineFormatter],
                    onEditingComplete: () {},
                    onSubmitted: isBusy ? null : (_) => unawaited(_addItem()),
                    decoration: const InputDecoration(
                      hintText: 'Добавить пункт...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('checklist-add-button'),
                  onPressed: isBusy ? null : () => unawaited(_addItem()),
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
          ],
        );
      },
    );
  }
}

typedef _HalfHoverEntry = ({int slotIndex, String source});

class _ChecklistSlot extends StatelessWidget {
  const new({
    required this.slotKey,
    required this.slotIndex,
    required this.height,
    required this.highlighted,
    required this.onReorder,
    this.alignHintTop = false,
  });

  final Key slotKey;
  final int slotIndex;
  final double height;
  final bool highlighted;
  final bool alignHintTop;
  final void Function(UniqueId itemId, int targetIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      key: slotKey,
      height: height,
      width: double.infinity,
      child: DragTarget<ChecklistItemDragData>(
        onWillAcceptWithDetails: (details) {
          return !isNoOpDrop(
            slotIndex: slotIndex,
            sourceIndex: details.data.sourceIndex,
            sameContainer: true,
          );
        },
        onAcceptWithDetails: (details) {
          onReorder(
            details.data.itemId,
            targetIndexForSlot(
              slotIndex: slotIndex,
              sourceIndex: details.data.sourceIndex,
              sameContainer: true,
            ),
          );
        },
        builder: (context, candidate, rejected) {
          final visible = highlighted || candidate.isNotEmpty;
          if (!visible) {
            return const SizedBox.expand();
          }
          return Align(
            alignment: alignHintTop ? Alignment.topCenter : Alignment.center,
            child: Container(
              key: checklistInsertionIndicatorKey,
              height: 2,
              width: double.infinity,
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChecklistHalfTarget extends StatelessWidget {
  const new({
    required this.slotIndex,
    required this.hoverSource,
    required this.onHoverChanged,
    required this.onReorder,
  });

  final int slotIndex;
  final String hoverSource;
  final void Function(int slotIndex, String source, {required bool active})
  onHoverChanged;
  final void Function(UniqueId itemId, int targetIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return DragTarget<ChecklistItemDragData>(
      onWillAcceptWithDetails: (details) {
        final accept = !isNoOpDrop(
          slotIndex: slotIndex,
          sourceIndex: details.data.sourceIndex,
          sameContainer: true,
        );
        onHoverChanged(slotIndex, hoverSource, active: accept);
        return accept;
      },
      onLeave: (_) => onHoverChanged(slotIndex, hoverSource, active: false),
      onAcceptWithDetails: (details) {
        onReorder(
          details.data.itemId,
          targetIndexForSlot(
            slotIndex: slotIndex,
            sourceIndex: details.data.sourceIndex,
            sameContainer: true,
          ),
        );
      },
      builder: (_, _, _) => const SizedBox.expand(),
    );
  }
}

class _ChecklistItemRow extends StatelessWidget {
  const new({
    required this.item,
    required this.sourceIndex,
    required this.isEditing,
    required this.isCardSubmitting,
    required this.isChecklistMutating,
    required this.canDrag,
    required this.isDragging,
    required this.isAnyDragging,
    required this.feedbackMaxWidth,
    required this.editController,
    required this.editFocusNode,
    required this.onToggle,
    required this.onStartEdit,
    required this.onSaveEdit,
    required this.onCancelEdit,
    required this.onDelete,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.onHalfHoverChanged,
    required this.onReorder,
    super.key,
  });

  final ChecklistItem item;
  final int sourceIndex;
  final bool isEditing;
  final bool isCardSubmitting;
  final bool isChecklistMutating;
  final bool canDrag;
  final bool isDragging;
  final bool isAnyDragging;
  final double feedbackMaxWidth;
  final TextEditingController editController;
  final FocusNode editFocusNode;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStartEdit;
  final VoidCallback onSaveEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onDragStarted;
  final VoidCallback onDragEnded;
  final void Function(int slotIndex, String source, {required bool active})
  onHalfHoverChanged;
  final void Function(UniqueId itemId, int targetIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final isBusy = isCardSubmitting || isChecklistMutating;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final itemId = item.id.getOrCrash();
    final compactButtonStyle = IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      minimumSize: const Size(26, 26),
      fixedSize: const Size(26, 26),
    );

    if (isEditing) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: const Key('checklist-item-edit-field'),
              controller: editController,
              focusNode: editFocusNode,
              autofocus: true,
              enabled: !isCardSubmitting,
              readOnly: isChecklistMutating,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              minLines: 1,
              maxLines: 4,
              inputFormatters: [singleLineNoNewlineFormatter],
              onEditingComplete: () {},
              onSubmitted: isBusy ? null : (_) => onSaveEdit(),
              decoration: const InputDecoration(isDense: true),
            ),
          ),
          IconButton(
            tooltip: 'Сохранить пункт',
            style: compactButtonStyle,
            icon: const Icon(Icons.check, size: 16),
            onPressed: isBusy ? null : onSaveEdit,
          ),
          IconButton(
            tooltip: 'Отменить редактирование',
            style: compactButtonStyle,
            icon: const Icon(Icons.close, size: 16),
            onPressed: isBusy ? null : onCancelEdit,
          ),
        ],
      );
    }

    final handleIcon = SizedBox(
      width: 22,
      height: 26,
      child: Center(
        child: Icon(
          Icons.drag_indicator,
          size: 16,
          color: canDrag
              ? colorScheme.onSurfaceVariant
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
        ),
      ),
    );

    final dragHandle = Draggable<ChecklistItemDragData>(
      key: checklistItemHandleKey(itemId),
      data: ChecklistItemDragData(itemId: item.id, sourceIndex: sourceIndex),
      maxSimultaneousDrags: canDrag ? 1 : 0,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: feedbackMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(
              item.title.getOrCrash(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium,
            ),
          ),
        ),
      ),
      onDragStarted: () => onDragStarted(itemId),
      onDraggableCanceled: (_, _) => onDragEnded(),
      onDragEnd: (_) => onDragEnded(),
      child: MouseRegion(
        cursor: canDrag ? SystemMouseCursors.grab : SystemMouseCursors.basic,
        child: Tooltip(message: 'Переместить пункт', child: handleIcon),
      ),
    );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        dragHandle,
        SizedBox(
          height: 26,
          child: Center(
            child: Checkbox(
              value: item.isCompleted,
              visualDensity: _compactCheckboxDensity,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: isBusy
                  ? null
                  : (checked) => onToggle(checked ?? false),
            ),
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: isBusy ? null : () => onToggle(!item.isCompleted),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: Text(
                item.title.getOrCrash(),
                softWrap: true,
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
          style: compactButtonStyle,
          icon: const Icon(Icons.edit_outlined, size: 16),
          onPressed: isBusy ? null : onStartEdit,
        ),
        IconButton(
          tooltip: 'Удалить пункт',
          style: compactButtonStyle,
          icon: const Icon(Icons.delete_outline, size: 16),
          onPressed: isBusy ? null : onDelete,
        ),
      ],
    );

    final content = Opacity(opacity: isDragging ? 0.4 : 1, child: row);

    return Stack(
      children: [
        content,
        if (isAnyDragging)
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  child: _ChecklistHalfTarget(
                    slotIndex: sourceIndex,
                    hoverSource: '${itemId}_top',
                    onHoverChanged: onHalfHoverChanged,
                    onReorder: onReorder,
                  ),
                ),
                Expanded(
                  child: _ChecklistHalfTarget(
                    slotIndex: sourceIndex + 1,
                    hoverSource: '${itemId}_bottom',
                    onHoverChanged: onHalfHoverChanged,
                    onReorder: onReorder,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
