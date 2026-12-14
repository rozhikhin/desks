import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/card_checklist_section.dart';
import 'package:desks/features/kanban/presentation/widgets/card_dialog_layout.dart';
import 'package:flutter/material.dart';

const _dialogScrollDragDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.unknown,
};
const _autoscrollEdgeCap = 40.0;
const _autoscrollEdgeAllowance = 24.0;
const _autoscrollStep = 18.0;
const _autoscrollInterval = Duration(milliseconds: 40);

/// Shared desktop scaffold for card creation and editing dialogs.
///
/// Handles width constraints (`cardDialogMaxWidth`), `PopScope` cancellation
/// (cancelling an inline checklist edit before closing), scrollable title,
/// description, and checklist content with vertical edge autoscroll during
/// checklist drag-and-drop, and a fixed card error banner above [actions].
class CardFormDialogScaffold extends StatefulWidget {
  /// Builds the shared form layout for a card dialog.
  const new({
    required this.dialogTitle,
    required this.titleController,
    required this.titleFocusNode,
    required this.descriptionController,
    required this.descriptionFocusNode,
    required this.checklistSectionKey,
    required this.autofocusTitle,
    required this.descriptionMaxLines,
    required this.isSubmitting,
    required this.isChecklistMutating,
    required this.cardFailure,
    required this.actions,
    super.key,
  });

  /// Heading displayed at the top of the dialog.
  final String dialogTitle;

  /// Controller bound to the card title field.
  final TextEditingController titleController;

  /// Focus node for the card title field.
  final FocusNode titleFocusNode;

  /// Controller bound to the card description field.
  final TextEditingController descriptionController;

  /// Focus node for the card description field.
  final FocusNode descriptionFocusNode;

  /// Global key shared with the dialog's [CardChecklistSection].
  final GlobalKey<CardChecklistSectionState> checklistSectionKey;

  /// Whether the card title field receives focus automatically on open.
  final bool autofocusTitle;

  /// Maximum visible line count for the description input before scrolling.
  final int descriptionMaxLines;

  /// Whether the enclosing card form submission is in progress.
  final bool isSubmitting;

  /// Whether any checklist mutation is currently running.
  final bool isChecklistMutating;

  /// Latest validation or persistence failure for the card itself, if any.
  final KanbanFailure? cardFailure;

  /// Bottom action row or wrap rendered below the optional error banner.
  final Widget actions;

  @override
  State<CardFormDialogScaffold> createState() => _CardFormDialogScaffoldState();
}

class _CardFormDialogScaffoldState extends State<CardFormDialogScaffold> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _scrollViewportKey = GlobalKey();
  Timer? _autoscrollTimer;
  double _autoscrollDelta = 0;
  Offset? _pointer;
  var _isChecklistDragging = false;
  var _isEditingChecklistItem = false;

  @override
  void dispose() {
    _stopAutoscroll();
    _scrollController.dispose();
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    _pointer = event.position;
    if (!_isChecklistDragging) {
      return;
    }
    _updateAutoscroll(event.position);
  }

  void _onDragActiveChanged(bool active) {
    if (_isChecklistDragging == active) {
      return;
    }
    _isChecklistDragging = active;
    if (!active) {
      _stopAutoscroll();
      return;
    }
    final pointer = _pointer;
    if (pointer != null) {
      _updateAutoscroll(pointer);
    }
  }

  void _updateAutoscroll(Offset global) {
    final zone = _edgeZone(global);
    if (zone == 0) {
      _stopAutoscroll();
      return;
    }
    _autoscrollDelta = zone * _autoscrollStep;
    _autoscrollTimer ??= Timer.periodic(_autoscrollInterval, (_) {
      _nudge(_autoscrollDelta);
    });
  }

  void _stopAutoscroll() {
    _autoscrollTimer?.cancel();
    _autoscrollTimer = null;
  }

  int _edgeZone(Offset global) {
    final box =
        _scrollViewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) {
      return 0;
    }
    final local = box.globalToLocal(global);
    final size = box.size;
    final inside =
        local.dx >= -_autoscrollEdgeAllowance &&
        local.dx <= size.width + _autoscrollEdgeAllowance &&
        local.dy >= -_autoscrollEdgeAllowance &&
        local.dy <= size.height + _autoscrollEdgeAllowance;
    if (!inside) {
      return 0;
    }
    final edge = math.min(_autoscrollEdgeCap, size.height * 0.25);
    if (local.dy <= edge) {
      return -1;
    }
    if (local.dy >= size.height - edge) {
      return 1;
    }
    return 0;
  }

  void _nudge(double delta) {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions) {
      return;
    }
    final next = (_scrollController.offset + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == _scrollController.offset) {
      return;
    }
    _scrollController.jumpTo(next);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxWidth = cardDialogMaxWidth(context);
    final isBusy = widget.isSubmitting || widget.isChecklistMutating;
    final scrollBehavior = ScrollConfiguration.of(context)
        .copyWith(dragDevices: _dialogScrollDragDevices);
    final cardFailure = widget.cardFailure;

    return PopScope(
      canPop: !isBusy && !_isEditingChecklistItem,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isBusy && _isEditingChecklistItem) {
          widget.checklistSectionKey.currentState?.cancelInlineEdit();
        }
      },
      child: Dialog(
        insetPadding: cardDialogInsetPadding,
        constraints: BoxConstraints(
          minWidth: math.min(280, maxWidth),
          maxWidth: maxWidth,
        ),
        child: Listener(
          onPointerDown: _onPointer,
          onPointerMove: _onPointer,
          onPointerUp: (_) => _stopAutoscroll(),
          onPointerCancel: (_) => _stopAutoscroll(),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.dialogTitle,
                  style: textTheme.headlineSmall,
                  softWrap: true,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ScrollConfiguration(
                    behavior: scrollBehavior,
                    child: Scrollbar(
                      controller: _scrollController,
                      child: SingleChildScrollView(
                        key: _scrollViewportKey,
                        controller: _scrollController,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 4),
                            TextField(
                              controller: widget.titleController,
                              focusNode: widget.titleFocusNode,
                              autofocus: widget.autofocusTitle,
                              enabled: !widget.isSubmitting,
                              readOnly: widget.isChecklistMutating,
                              decoration: const InputDecoration(
                                labelText: 'Название',
                              ),
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              minLines: 1,
                              maxLines: 3,
                              inputFormatters: [singleLineNoNewlineFormatter],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: widget.descriptionController,
                              focusNode: widget.descriptionFocusNode,
                              enabled: !widget.isSubmitting,
                              readOnly: widget.isChecklistMutating,
                              decoration: const InputDecoration(
                                labelText: 'Описание',
                              ),
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              minLines: 3,
                              maxLines: widget.descriptionMaxLines,
                            ),
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            CardChecklistSection(
                              key: widget.checklistSectionKey,
                              isCardSubmitting: widget.isSubmitting,
                              onDragActiveChanged: _onDragActiveChanged,
                              onEditingChanged: (editing) {
                                if (_isEditingChecklistItem != editing) {
                                  setState(() {
                                    _isEditingChecklistItem = editing;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (cardFailure != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    mapKanbanFailureToMessage(cardFailure),
                    key: const Key('card-dialog-error-text'),
                    softWrap: true,
                    style: TextStyle(color: colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                widget.actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
