import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Operation mode of [CardTransferDialog].
enum CardTransferMode {
  /// Move an existing card to another column or board.
  move,

  /// Create a copy of an existing card in a target column on any owned board.
  copy,
}

/// Modal dialog for selecting a target board and column to move or copy a card.
///
/// Escape dismisses while idle. Pops with `true` when [onSubmit] succeeds.
class CardTransferDialog extends StatefulWidget {
  /// Preselects [currentBoardId] and [currentListId] after [loadTargets]
  /// resolves.
  const new({
    required this.mode,
    required this.currentBoardId,
    required this.currentListId,
    required this.loadTargets,
    required this.onSubmit,
    super.key,
  });

  /// Whether the dialog moves or copies the card.
  final CardTransferMode mode;

  /// Board where the card currently lives.
  final UniqueId currentBoardId;

  /// Column where the card currently lives.
  final UniqueId currentListId;

  /// Loads all owned boards and their columns in display order.
  final Future<Either<KanbanFailure, List<BoardWithLists>>> Function()
  loadTargets;

  /// Persists the move/copy to [targetBoardId] and [targetListId].
  final Future<Either<KanbanFailure, Unit>> Function({
    required UniqueId targetBoardId,
    required UniqueId targetListId,
  })
  onSubmit;

  @override
  State<CardTransferDialog> createState() => _CardTransferDialogState();
}

class _CardTransferDialogState extends State<CardTransferDialog> {
  bool _isLoading = true;
  KanbanFailure? _loadFailure;
  List<BoardWithLists> _targets = const <BoardWithLists>[];
  UniqueId? _selectedBoardId;
  UniqueId? _selectedListId;

  @override
  void initState() {
    super.initState();
    unawaited(_fetchTargets());
  }

  Future<void> _fetchTargets() async {
    final result = await widget.loadTargets();
    if (!mounted) {
      return;
    }
    result.match(
      (failure) {
        setState(() {
          _isLoading = false;
          _loadFailure = failure;
        });
      },
      (targets) {
        final initialBoard = _resolveInitialBoard(targets);
        final initialList = _resolveInitialList(initialBoard);
        setState(() {
          _isLoading = false;
          _loadFailure = null;
          _targets = targets;
          _selectedBoardId = initialBoard?.board.id;
          _selectedListId = initialList?.id;
        });
      },
    );
  }

  BoardWithLists? _resolveInitialBoard(List<BoardWithLists> targets) {
    if (targets.isEmpty) {
      return null;
    }
    for (final item in targets) {
      if (item.board.id == widget.currentBoardId) {
        return item;
      }
    }
    return targets.first;
  }

  BoardList? _resolveInitialList(BoardWithLists? target) {
    if (target == null || target.lists.isEmpty) {
      return null;
    }
    if (target.board.id == widget.currentBoardId) {
      for (final list in target.lists) {
        if (list.id == widget.currentListId) {
          return list;
        }
      }
    }
    return target.lists.first;
  }

  BoardWithLists? get _selectedBoard {
    final boardId = _selectedBoardId;
    if (boardId == null) {
      return null;
    }
    for (final item in _targets) {
      if (item.board.id == boardId) {
        return item;
      }
    }
    return null;
  }

  void _onBoardChanged(UniqueId? nextBoardId) {
    if (nextBoardId == null || nextBoardId == _selectedBoardId) {
      return;
    }
    BoardWithLists? nextBoard;
    for (final item in _targets) {
      if (item.board.id == nextBoardId) {
        nextBoard = item;
        break;
      }
    }
    setState(() {
      _selectedBoardId = nextBoardId;
      _selectedListId = _resolveInitialList(nextBoard)?.id;
    });
  }

  bool get _canConfirm {
    if (_isLoading || _loadFailure != null) {
      return false;
    }
    final boardId = _selectedBoardId;
    final listId = _selectedListId;
    if (boardId == null || listId == null) {
      return false;
    }
    if (widget.mode == CardTransferMode.move &&
        boardId == widget.currentBoardId &&
        listId == widget.currentListId) {
      return false;
    }
    return true;
  }

  Future<void> _submit(BuildContext context) async {
    final targetBoardId = _selectedBoardId;
    final targetListId = _selectedListId;
    if (targetBoardId == null || targetListId == null || !_canConfirm) {
      return;
    }
    final cubit = context.read<DialogActionCubit>();
    final succeeded = await cubit.run(
      () => widget.onSubmit(
        targetBoardId: targetBoardId,
        targetListId: targetListId,
      ),
    );
    if (succeeded && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final heading = widget.mode == CardTransferMode.move
        ? 'Переместить карточку'
        : 'Копировать карточку';
    final confirmLabel = widget.mode == CardTransferMode.move
        ? 'Переместить'
        : 'Копировать';
    final selectedBoard = _selectedBoard;
    final lists = selectedBoard?.lists ?? const <BoardList>[];

    return BlocProvider(
      create: (_) => DialogActionCubit(),
      child: BlocBuilder<DialogActionCubit, DialogActionState>(
        builder: (context, state) {
          final submitFailure = state.failure;
          final effectiveCanConfirm = _canConfirm && !state.isSubmitting;

          return PopScope(
            canPop: !state.isSubmitting,
            child: AlertDialog(
              title: Text(heading),
              content: SizedBox(
                width: 400,
                child: _buildBody(
                  context: context,
                  colorScheme: colorScheme,
                  isSubmitting: state.isSubmitting,
                  lists: lists,
                  submitFailure: submitFailure,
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
                  onPressed: effectiveCanConfirm
                      ? () => unawaited(_submit(context))
                      : null,
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(confirmLabel),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required ColorScheme colorScheme,
    required bool isSubmitting,
    required List<BoardList> lists,
    required KanbanFailure? submitFailure,
  }) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final loadFailure = _loadFailure;
    if (loadFailure != null) {
      return Text(
        mapKanbanFailureToMessage(loadFailure),
        style: TextStyle(color: colorScheme.error),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<UniqueId>(
          key: const Key('transfer_board_dropdown'),
          initialValue: _selectedBoardId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Доска'),
          items: [
            for (final item in _targets)
              DropdownMenuItem<UniqueId>(
                value: item.board.id,
                child: Text(
                  item.board.title.getOrCrash(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: isSubmitting ? null : _onBoardChanged,
        ),
        const SizedBox(height: 16),
        if (lists.isEmpty)
          Text(
            'На выбранной доске нет колонок',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          )
        else
          DropdownButtonFormField<UniqueId>(
            key: ValueKey<String>(
              'transfer_list_${_selectedBoardId?.getOrCrash() ?? ''}',
            ),
            initialValue: _selectedListId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Колонка'),
            items: [
              for (final list in lists)
                DropdownMenuItem<UniqueId>(
                  value: list.id,
                  child: Text(
                    list.title.getOrCrash(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: isSubmitting
                ? null
                : (nextListId) {
                    if (nextListId != null) {
                      setState(() => _selectedListId = nextListId);
                    }
                  },
          ),
        if (submitFailure != null) ...[
          const SizedBox(height: 12),
          Text(
            mapKanbanFailureToMessage(submitFailure),
            style: TextStyle(color: colorScheme.error),
          ),
        ],
      ],
    );
  }
}
