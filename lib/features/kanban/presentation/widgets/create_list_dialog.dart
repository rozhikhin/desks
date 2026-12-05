import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// AlertDialog «Новая колонка».
///
/// Requires a [BoardDetailBloc] above this widget. Escape dismisses the
/// route. Enter submits the title. Success closes the dialog when
/// [BoardDetailState.listCreatedNonce] changes.
class CreateListDialog extends StatefulWidget {
  /// New-column dialog bound to the nearest [BoardDetailBloc].
  const new({super.key});

  @override
  State<CreateListDialog> createState() => _CreateListDialogState();
}

class _CreateListDialogState extends State<CreateListDialog> {
  final _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<BoardDetailBloc>();
    if (bloc.state.isSubmittingList) {
      return;
    }
    bloc.add(
      BoardDetailEvent.createListRequested(title: _titleController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) =>
          previous.listCreatedNonce != current.listCreatedNonce,
      listener: (context, state) => Navigator.of(context).pop(),
      child: BlocBuilder<BoardDetailBloc, BoardDetailState>(
        builder: (context, state) {
          final failure = state.listFailure;
          return AlertDialog(
            title: const Text('Новая колонка'),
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
                onPressed: state.isSubmittingList ? null : _submit,
                child: state.isSubmittingList
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Создать'),
              ),
            ],
          );
        },
      ),
    );
  }
}
