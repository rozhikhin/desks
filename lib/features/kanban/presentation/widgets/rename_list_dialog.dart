import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// AlertDialog «Переименовать колонку».
///
/// Requires a [BoardDetailBloc] above this widget. Escape dismisses the
/// route. Enter submits the single-line title. Success closes the dialog
/// when [BoardDetailState.listRenamedNonce] changes.
class RenameListDialog extends StatefulWidget {
  /// Rename dialog prefilled with [list]'s current title.
  const new({required this.list, super.key});

  /// Column being renamed.
  final BoardList list;

  @override
  State<RenameListDialog> createState() => _RenameListDialogState();
}

class _RenameListDialogState extends State<RenameListDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.list.title.getOrCrash(),
  );

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<BoardDetailBloc>();
    if (bloc.state.isRenamingList) {
      return;
    }
    bloc.add(
      BoardDetailEvent.renameListRequested(
        listId: widget.list.id,
        title: _titleController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) =>
          previous.listRenamedNonce != current.listRenamedNonce,
      listener: (context, state) => Navigator.of(context).pop(),
      child: BlocBuilder<BoardDetailBloc, BoardDetailState>(
        builder: (context, state) {
          final failure = state.listRenameFailure;
          return AlertDialog(
            title: const Text('Переименовать колонку'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _titleController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Название'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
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
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: state.isRenamingList ? null : _submit,
                child: state.isRenamingList
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Сохранить'),
              ),
            ],
          );
        },
      ),
    );
  }
}
