import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';

/// AlertDialog «Создать доску».
///
/// Requires a [BoardsBloc] above this widget. Escape dismisses the route.
/// Enter submits the single-line title. Success closes the dialog when
/// [BoardsState.createdNonce] changes.
class CreateBoardDialog extends StatefulWidget {
  /// Create-board dialog bound to the nearest [BoardsBloc].
  const new({super.key});

  @override
  State<CreateBoardDialog> createState() => _CreateBoardDialogState();
}

class _CreateBoardDialogState extends State<CreateBoardDialog> {
  final _titleController = TextEditingController();
  String _colorHex = BoardColor.defaultHex;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<BoardsBloc>();
    if (bloc.state.isSubmitting) {
      return;
    }
    bloc.add(
      BoardsEvent.createBoardRequested(
        title: _titleController.text,
        colorHex: _colorHex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardsBloc, BoardsState>(
      listenWhen: (previous, current) =>
          previous.createdNonce != current.createdNonce,
      listener: (context, state) => Navigator.of(context).pop(),
      child: BlocBuilder<BoardsBloc, BoardsState>(
        builder: (context, state) {
          final failure = state.submitFailure;
          return AlertDialog(
            title: const Text('Создать доску'),
            content: SingleChildScrollView(
              child: Column(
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
                  const SizedBox(height: 12),
                  const Text('Цвет'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in boardPalette)
                        Tooltip(
                          message: entry.label,
                          child: ChoiceChip(
                            label: Text(entry.label),
                            selected: _colorHex == entry.hex,
                            showCheckmark: false,
                            avatar: CircleAvatar(
                              backgroundColor: entry.color,
                              radius: 10,
                            ),
                            onSelected: state.isSubmitting
                                ? null
                                : (_) {
                                    setState(() => _colorHex = entry.hex);
                                  },
                          ),
                        ),
                    ],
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
                onPressed: state.isSubmitting ? null : _submit,
                child: state.isSubmitting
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
