import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// AlertDialog «Новая карточка».
///
/// Requires a [BoardDetailBloc] above this widget. Escape dismisses the
/// route. Enter in the description inserts a newline and does not submit.
/// Success closes the dialog when [BoardDetailState.cardCreatedNonce]
/// changes.
class CreateCardDialog extends StatefulWidget {
  /// New-card dialog for [listId] on the open board.
  const new({required this.listId, super.key});

  /// Column that receives the card.
  final UniqueId listId;

  @override
  State<CreateCardDialog> createState() => _CreateCardDialogState();
}

class _CreateCardDialogState extends State<CreateCardDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<BoardDetailBloc>();
    if (bloc.state.isSubmittingCard) {
      return;
    }
    bloc.add(
      BoardDetailEvent.createCardRequested(
        listId: widget.listId,
        title: _titleController.text,
        description: _descriptionController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) =>
          previous.cardCreatedNonce != current.cardCreatedNonce,
      listener: (context, state) => Navigator.of(context).pop(),
      child: BlocBuilder<BoardDetailBloc, BoardDetailState>(
        builder: (context, state) {
          final failure = state.cardFailure;
          return AlertDialog(
            title: const Text('Новая карточка'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _titleController,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Название'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Описание'),
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    minLines: 3,
                    maxLines: 5,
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
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: state.isSubmittingCard ? null : _submit,
                child: state.isSubmittingCard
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
