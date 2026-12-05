import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/features/auth/presentation/auth_failure_mapper.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_state.dart';
import 'package:trello_clone/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:trello_clone/features/kanban/presentation/widgets/create_board_dialog.dart';

/// Board list for `/boards`.
class BoardsPage extends StatelessWidget {
  /// Protected screen for an authenticated session.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return switch (auth) {
      AuthAuthenticated(:final user) => BlocProvider(
        key: ValueKey<String>(user.id.getOrCrash()),
        create: (context) {
          return BoardsBloc(context.read<BoardsService>())
            ..add(BoardsEvent.started(user.id));
        },
        child: const _BoardsView(),
      ),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }
}

class _BoardsView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BoardsBloc, BoardsState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Доски'),
            actions: [
              if (state.boards.isNotEmpty)
                IconButton(
                  tooltip: 'Создать доску',
                  onPressed: () => _openCreateBoardDialog(context),
                  icon: const Icon(Icons.add),
                ),
              const _LogoutButton(),
            ],
          ),
          body: Column(
            children: [
              const _LogoutFailureText(),
              if (state.loadFailure != null && state.boards.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    mapKanbanFailureToMessage(state.loadFailure!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(child: _BoardsBody(state: state)),
            ],
          ),
        );
      },
    );
  }
}

class _BoardsBody extends StatelessWidget {
  const new({required this.state});

  final BoardsState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.boards.isEmpty && state.loadFailure == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final failure = state.loadFailure;
    if (failure != null && state.boards.isEmpty) {
      return Center(child: Text(mapKanbanFailureToMessage(failure)));
    }
    if (state.boards.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('У вас пока нет досок'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _openCreateBoardDialog(context),
              child: const Text('Создайте первую доску'),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 320,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.5,
      ),
      itemCount: state.boards.length,
      itemBuilder: (context, index) {
        return _BoardTile(board: state.boards[index]);
      },
    );
  }
}

class _BoardTile extends StatelessWidget {
  const new({required this.board});

  final Board board;

  @override
  Widget build(BuildContext context) {
    final background = colorFromBoardHex(board.color.getOrCrash());
    final foreground = foregroundOnBoardColor(background);
    return Material(
      key: ValueKey<String>(board.id.getOrCrash()),
      color: background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/boards/${board.id.getOrCrash()}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            board.title.getOrCrash(),
            style: TextStyle(color: foreground, fontSize: 18),
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final loggingOut = switch (auth) {
      AuthAuthenticated(:final isLoggingOut) => isLoggingOut,
      _ => false,
    };
    return TextButton(
      key: const Key('logout_button'),
      onPressed: loggingOut
          ? null
          : () {
              context.read<AuthBloc>().add(const AuthEvent.logoutRequested());
            },
      child: loggingOut
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text('Выйти'),
    );
  }
}

class _LogoutFailureText extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final failure = switch (auth) {
      AuthAuthenticated(:final failure) => failure,
      _ => null,
    };
    if (failure == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Text(
        mapAuthFailureToMessage(failure),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

void _openCreateBoardDialog(BuildContext context) {
  final bloc = context.read<BoardsBloc>()
    ..add(const BoardsEvent.submitFailureCleared());
  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return BlocProvider<BoardsBloc>.value(
          value: bloc,
          child: const CreateBoardDialog(),
        );
      },
    ).whenComplete(() {
      if (!bloc.isClosed) {
        bloc.add(const BoardsEvent.submitFailureCleared());
      }
    }),
  );
}
