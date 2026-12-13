import 'dart:async';

import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_event.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_state.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/card_preview_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/today_board_columns.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/presentation/settings_failure_mapper.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Virtual «Сегодня» board screen (`/boards/today`).
class TodayBoardPage extends StatelessWidget {
  /// Protected screen for an authenticated session.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return switch (auth) {
      AuthAuthenticated(:final user) => BlocProvider<TodayBoardBloc>(
        key: ValueKey<String>('today:${user.id.getOrCrash()}'),
        create: (context) {
          return TodayBoardBloc(
            context.read<TodayBoardService>(),
            context.read<UserPreferencesService>(),
          )..add(TodayBoardEvent.started(user.id));
        },
        child: const _TodayBoardView(),
      ),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }
}

class _TodayBoardView extends StatefulWidget {
  const new();

  @override
  State<_TodayBoardView> createState() => _TodayBoardViewState();
}

class _TodayBoardViewState extends State<_TodayBoardView> {
  var _redirectScheduled = false;

  bool _isTodayActiveRoute(BuildContext context) {
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isCurrentRoute) {
      return false;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.routerDelegate.currentConfiguration.uri.path ==
          '/boards/today';
    }
    return true;
  }

  void _redirectIfDisabledAndActive(
    BuildContext context, {
    required bool isDisabled,
  }) {
    if (!isDisabled || _redirectScheduled || !_isTodayActiveRoute(context)) {
      return;
    }
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isTodayActiveRoute(context)) {
        _redirectScheduled = false;
        return;
      }
      Navigator.of(
        context,
        rootNavigator: true,
      ).popUntil((route) => route is! PopupRoute<dynamic>);
      context.go('/boards');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to route visibility changes so popping /settings re-evaluates.
    ModalRoute.of(context);
    _redirectIfDisabledAndActive(
      context,
      isDisabled: context.read<TodayBoardBloc>().state.isDisabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TodayBoardBloc, TodayBoardState>(
      listenWhen: (previous, current) =>
          !previous.isDisabled && current.isDisabled,
      listener: (context, state) {
        _redirectIfDisabledAndActive(context, isDisabled: state.isDisabled);
      },
      child: const _TodayBoardScaffold(),
    );
  }
}

class _TodayBoardScaffold extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final background = colorFromBoardHex(TodayBoardRules.boardColorHex);
    final foreground = foregroundOnBoardColor(background);
    final titleTextStyle = Theme.of(context).appBarTheme.titleTextStyle
        ?.copyWith(color: foreground);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: foreground,
        titleTextStyle: titleTextStyle,
        leading: IconButton(
          tooltip: 'К доскам',
          onPressed: () => context.go('/boards'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(TodayBoardRules.boardTitle),
        actions: [AppMenuButton(iconColor: foreground)],
      ),
      body: BlocBuilder<TodayBoardBloc, TodayBoardState>(
        builder: (context, state) {
          if (state.isDisabled) {
            return const SizedBox.shrink();
          }
          final board = state.board;
          final loadFailure = state.loadFailure;
          final preferencesFailure = state.preferencesFailure;
          if (state.isLoading &&
              board == null &&
              loadFailure == null &&
              preferencesFailure == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final failureMessages = <String>[
            if (preferencesFailure != null)
              mapSettingsFailureToMessage(preferencesFailure),
            if (loadFailure != null) mapKanbanFailureToMessage(loadFailure),
          ];
          if (board == null) {
            if (failureMessages.isEmpty) {
              return const SizedBox.shrink();
            }
            return Center(
              child: Text(
                failureMessages.join('\n'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            );
          }
          return Column(
            children: [
              if (failureMessages.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    failureMessages.join('\n'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(
                child: board.isEmpty
                    ? _EmptyTodayBoard(
                        onBackToBoards: () => context.go('/boards'),
                      )
                    : TodayBoardColumns(
                        columns: board.columns,
                        onOpenSourceBoard: (boardId) =>
                            context.go('/boards/${boardId.getOrCrash()}'),
                        onOpenCard: (sourceBoard, card) =>
                            _openCardPreview(context, sourceBoard, card),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyTodayBoard extends StatelessWidget {
  const new({required this.onBackToBoards});

  final VoidCallback onBackToBoards;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'На сегодня нет задач в работе',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Создайте на любой доске колонку «В работе» и добавьте в неё '
                'карточки — они появятся здесь автоматически.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onBackToBoards,
                child: const Text('К доскам'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openCardPreview(
  BuildContext context,
  Board sourceBoard,
  KanbanCard card,
) {
  unawaited(
    showDialog<void>(
      context: context,
      builder: (_) => CardPreviewDialog(
        card: card,
        sourceBoard: sourceBoard,
        onOpenSourceBoard: () {
          if (context.mounted) {
            context.go('/boards/${sourceBoard.id.getOrCrash()}');
          }
        },
      ),
    ),
  );
}
