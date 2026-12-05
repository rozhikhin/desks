import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/board_columns.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/create_card_dialog.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/create_list_dialog.dart';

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
          return BoardDetailBloc(context.read<BoardDetailService>())..add(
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

class _BoardDetailView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BlocListener<BoardDetailBloc, BoardDetailState>(
      listenWhen: (previous, current) => !previous.notFound && current.notFound,
      listener: (context, state) => context.go('/boards'),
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
        if (failure != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              mapKanbanFailureToMessage(failure),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Expanded(
          child: detail.lists.isEmpty
              ? _EmptyBoard(onAdd: () => _openCreateListDialog(context))
              : BoardColumns(
                  lists: detail.lists,
                  onAddList: () => _openCreateListDialog(context),
                  onAddCard: (listId) => _openCreateCardDialog(context, listId),
                ),
        ),
      ],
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
