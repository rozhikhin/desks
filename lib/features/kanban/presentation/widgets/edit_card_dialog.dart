import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/delete_confirm_dialog.dart';

/// Dialog «Редактировать карточку».
///
/// Uses [Dialog] (not [AlertDialog]) per `openspec/specs/kanban/cards.md`.
/// Enter inside the description inserts a newline and does not submit.
/// Clicking «Удалить» opens a nested confirmation [AlertDialog].
class EditCardDialog extends StatefulWidget {
  /// Edit dialog prefilled with [card]'s current title and description.
  const new({required this.card, super.key});

  /// Card being edited or deleted.
  final KanbanCard card;

  @override
  State<EditCardDialog> createState() => _EditCardDialogState();
}

class _EditCardDialogState extends State<EditCardDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.card.title.getOrCrash(),
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.card.description.getOrCrash());

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<BoardDetailBloc>();
    if (bloc.state.isUpdatingCard) {
      return;
    }
    bloc.add(
      BoardDetailEvent.updateCardRequested(
        cardId: widget.card.id,
        title: _titleController.text,
        description: _descriptionController.text,
      ),
    );
  }

  Future<void> _openDeleteConfirm() async {
    final bloc = context.read<BoardDetailBloc>();
    if (bloc.state.isUpdatingCard) {
      return;
    }
    bloc.add(const BoardDetailEvent.cardDeleteFailureCleared());
    final deleted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: BlocConsumer<BoardDetailBloc, BoardDetailState>(
            listenWhen: (previous, current) =>
                previous.cardDeletedNonce != current.cardDeletedNonce,
            listener: (context, state) => Navigator.of(context).pop(true),
            builder: (context, state) {
              return DeleteConfirmDialog(
                title: 'Удалить карточку?',
                message:
                    'Карточка будет удалена без возможности восстановления.',
                isDeleting: state.isDeletingCard,
                failure: state.cardDeleteFailure,
                onCancel: () => Navigator.of(context).pop(false),
                onConfirm: () {
                  bloc.add(
                    BoardDetailEvent.deleteCardRequested(
                      cardId: widget.card.id,
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
    if (!bloc.isClosed) {
      bloc.add(const BoardDetailEvent.cardDeleteFailureCleared());
    }
    if ((deleted ?? false) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) =>
          previous.cardUpdatedNonce != current.cardUpdatedNonce,
      listener: (context, state) => Navigator.of(context).pop(),
      child: BlocBuilder<BoardDetailBloc, BoardDetailState>(
        builder: (context, state) {
          final failure = state.cardUpdateFailure;
          return Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Редактировать карточку',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Название',
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Описание',
                        ),
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        minLines: 4,
                        maxLines: 8,
                      ),
                      if (failure != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          mapKanbanFailureToMessage(failure),
                          style: TextStyle(color: colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          TextButton(
                            onPressed: state.isUpdatingCard
                                ? null
                                : _openDeleteConfirm,
                            style: TextButton.styleFrom(
                              foregroundColor: colorScheme.error,
                            ),
                            child: const Text('Удалить'),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Отмена'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: state.isUpdatingCard ? null : _submit,
                            child: state.isUpdatingCard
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
          );
        },
      ),
    );
  }
}
