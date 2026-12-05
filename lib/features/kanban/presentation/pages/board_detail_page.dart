import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/board_columns.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/create_card_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/create_list_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/delete_confirm_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/edit_card_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/rename_board_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/rename_list_dialog.dart';

/// Open board for `/boards/:boardId`.
class BoardDetailPage extends StatelessWidget {
  /// [boardId] is the path segment of `/boards/:boardId`.
  const new({required this.boardId, super.key});

  /// Identifier from the route. Passed through [UniqueId.fromTrustedString].
  final String boardId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return switch (auth) {
      AuthAuthenticated(:final user) => BlocProvider(
        key: ValueKey<String>(boardId),
        create: (context) {
          return BoardDetailBloc(
            context.read<BoardDetailService>(),
            context.read<BoardsService>(),
          )..add(
            BoardDetailEvent.started(
              ownerId: user.id,
              boardId: UniqueId.fromTrustedString(boardId),
            ),
          );
        },
        child: const _BoardDetailView(),
      ),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }
}

bool _shouldLeaveBoard(BoardDetailState state) {
  return state.notFound || state.boardDeleted;
}

class _BoardDetailView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) =>
          !_shouldLeaveBoard(previous) && _shouldLeaveBoard(current),
      listener: (context, state) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).popUntil((route) => route is! PopupRoute<dynamic>);
        context.go('/boards');
      },
      child: const _BoardDetailScaffold(),
    );
  }
}

class _BoardDetailScaffold extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BoardDetailBloc, BoardDetailState>(
      builder: (context, state) {
        final detail = state.detail;
        final background = detail == null
            ? null
            : colorFromBoardHex(detail.board.color.getOrCrash());
        final foreground = background == null
            ? null
            : foregroundOnBoardColor(background);
        return Scaffold(
          appBar: AppBar(
            backgroundColor: background,
            foregroundColor: foreground,
            leading: IconButton(
              tooltip: 'К доскам',
              onPressed: () => context.go('/boards'),
              icon: const Icon(Icons.arrow_back),
            ),
            title: Text(detail?.board.title.getOrCrash() ?? ''),
            actions: [
              if (detail != null) ...[
                IconButton(
                  tooltip: 'Переименовать доску',
                  onPressed: () =>
                      _openRenameBoardDialog(context, detail.board),
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  tooltip: 'Удалить доску',
                  onPressed: () => _openDeleteBoardDialog(context),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          body: _BoardDetailBody(state: state),
        );
      },
    );
  }
}

class _BoardDetailBody extends StatelessWidget {
  const new({required this.state});

  final BoardDetailState state;

  @override
  Widget build(BuildContext context) {
    final detail = state.detail;
    if (state.isLoading && detail == null && state.loadFailure == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (detail == null) {
      final failure = state.loadFailure;
      if (failure == null) {
        return const SizedBox.shrink();
      }
      return Center(child: Text(mapKanbanFailureToMessage(failure)));
    }
    final failure = state.loadFailure;
    return Column(
      children: [
        if (failure != null) _BoardMessage(failure: failure),
        if (state.moveFailure != null)
          _BoardMessage(failure: state.moveFailure!),
        Expanded(
          child: detail.lists.isEmpty
              ? _EmptyBoard(onAdd: () => _openCreateListDialog(context))
              : BoardColumns(
                  lists: detail.lists,
                  onAddList: () => _openCreateListDialog(context),
                  onAddCard: (listId) => _openCreateCardDialog(context, listId),
                  onRenameList: (list) => _openRenameListDialog(context, list),
                  onDeleteList: (list) => _openDeleteListDialog(context, list),
                  onOpenCard: (card) => _openEditCardDialog(context, card),
                  onReorderList: (listId, targetIndex) {
                    context.read<BoardDetailBloc>().add(
                      BoardDetailEvent.orderActionRequested(
                        BoardOrderAction.reorderLists(
                          listId: listId,
                          targetIndex: targetIndex,
                        ),
                      ),
                    );
                  },
                  onMoveCard: (cardId, targetListId, targetIndex) {
                    context.read<BoardDetailBloc>().add(
                      BoardDetailEvent.orderActionRequested(
                        BoardOrderAction.moveCard(
                          cardId: cardId,
                          targetListId: targetListId,
                          targetIndex: targetIndex,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _BoardMessage extends StatelessWidget {
  const new({required this.failure});

  final KanbanFailure failure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Text(
        mapKanbanFailureToMessage(failure),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const new({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('На доске пока нет колонок'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onAdd,
            child: const Text('Добавьте первую колонку'),
          ),
        ],
      ),
    );
  }
}

void _openRenameBoardDialog(BuildContext context, Board board) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.boardRenameFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: BlocConsumer<BoardDetailBloc, BoardDetailState>(
            listenWhen: (previous, current) =>
                previous.boardRenamedNonce != current.boardRenamedNonce,
            listener: (context, state) => Navigator.of(context).pop(),
            builder: (context, state) {
              return RenameBoardDialog(
                initialTitle: board.title.getOrCrash(),
                isSubmitting: state.isRenamingBoard,
                failure: state.boardRenameFailure,
                onSubmit: (title) {
                  bloc.add(BoardDetailEvent.renameBoardRequested(title: title));
                },
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.boardRenameFailureCleared());
      }
    }),
  );
}

void _openDeleteBoardDialog(BuildContext context) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.boardDeleteFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: BlocBuilder<BoardDetailBloc, BoardDetailState>(
            builder: (context, state) {
              return DeleteConfirmDialog(
                title: 'Удалить доску?',
                message:
                    'Доска и все её колонки и карточки будут удалены без '
                    'возможности восстановления.',
                isDeleting: state.isDeletingBoard,
                failure: state.boardDeleteFailure,
                onConfirm: () {
                  bloc.add(const BoardDetailEvent.deleteBoardRequested());
                },
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.boardDeleteFailureCleared());
      }
    }),
  );
}

void _openCreateListDialog(BuildContext context) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.listFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: const CreateListDialog(),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.listFailureCleared());
      }
    }),
  );
}

void _openRenameListDialog(BuildContext context, BoardList list) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.listRenameFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: RenameListDialog(list: list),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.listRenameFailureCleared());
      }
    }),
  );
}

void _openDeleteListDialog(BuildContext context, BoardList list) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.listDeleteFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: BlocConsumer<BoardDetailBloc, BoardDetailState>(
            listenWhen: (previous, current) =>
                previous.listDeletedNonce != current.listDeletedNonce,
            listener: (context, state) => Navigator.of(context).pop(),
            builder: (context, state) {
              return DeleteConfirmDialog(
                title: 'Удалить колонку?',
                message:
                    'Колонка и все карточки внутри неё будут удалены без '
                    'возможности восстановления.',
                isDeleting: state.isDeletingList,
                failure: state.listDeleteFailure,
                onConfirm: () {
                  bloc.add(
                    BoardDetailEvent.deleteListRequested(listId: list.id),
                  );
                },
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.listDeleteFailureCleared());
      }
    }),
  );
}

void _openCreateCardDialog(BuildContext context, UniqueId listId) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.cardFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: CreateCardDialog(listId: listId),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.cardFailureCleared());
      }
    }),
  );
}

void _openEditCardDialog(BuildContext context, KanbanCard card) {
  final bloc = context.read<BoardDetailBloc>()
    ..add(const BoardDetailEvent.cardUpdateFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardDetailBloc>.value(
          value: bloc,
          child: EditCardDialog(card: card),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardDetailEvent.cardUpdateFailureCleared());
      }
    }),
  );
}
