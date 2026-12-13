import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/presentation/auth_failure_mapper.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_event.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_state.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/dnd/kanban_dnd.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/create_board_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_dialogs.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_menu_items.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/presentation/settings_failure_mapper.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

const _autoscrollEdge = 56.0;
const _autoscrollStep = 24.0;
const _autoscrollInterval = Duration(milliseconds: 40);

const _scrollDragDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.unknown,
};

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
          return BoardsBloc(
            context.read<BoardsService>(),
            context.read<UserPreferencesService>(),
          )..add(BoardsEvent.started(user.id));
        },
        child: _BoardsView(ownerId: user.id),
      ),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }
}

class _BoardsView extends StatelessWidget {
  const new({required this.ownerId});

  final UniqueId ownerId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BoardsBloc, BoardsState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Доски'),
            actions: [
              if (state.boards.isNotEmpty || state.showTodayBoard)
                IconButton(
                  tooltip: 'Создать доску',
                  onPressed: () => _openCreateBoardDialog(context, ownerId),
                  icon: const Icon(Icons.add),
                ),
              const _LogoutButton(),
              const AppMenuButton(),
            ],
          ),
          body: Column(
            children: [
              const _LogoutFailureText(),
              if (state.preferencesFailure != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    mapSettingsFailureToMessage(state.preferencesFailure!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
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
              if (state.reorderFailure != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    mapKanbanFailureToMessage(state.reorderFailure!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(
                child: _BoardsBody(ownerId: ownerId, state: state),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BoardsBody extends StatelessWidget {
  const new({required this.ownerId, required this.state});

  final UniqueId ownerId;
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
    if (state.boards.isEmpty && !state.showTodayBoard) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('У вас пока нет досок'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _openCreateBoardDialog(context, ownerId),
              child: const Text('Создайте первую доску'),
            ),
          ],
        ),
      );
    }
    return _BoardsGrid(
      ownerId: ownerId,
      boards: state.boards,
      showTodayBoard: state.showTodayBoard,
    );
  }
}

class _BoardsGrid extends StatefulWidget {
  const new({
    required this.ownerId,
    required this.boards,
    required this.showTodayBoard,
  });

  final UniqueId ownerId;
  final List<Board> boards;
  final bool showTodayBoard;

  @override
  State<_BoardsGrid> createState() => _BoardsGridState();
}

class _BoardsGridState extends State<_BoardsGrid> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _gridKey = GlobalKey();
  Timer? _autoscrollTimer;
  double _autoscrollDelta = 0;
  String? _draggingBoardId;
  Offset? _pointer;

  @override
  void dispose() {
    _stopAutoscroll();
    _scrollController.dispose();
    super.dispose();
  }

  void _rememberPointer(PointerEvent event) {
    _pointer = event.position;
    if (_draggingBoardId != null) {
      _updateAutoscroll(event.position);
    }
  }

  void _beginDrag(String boardId) {
    _stopAutoscroll();
    setState(() {
      _draggingBoardId = boardId;
    });
    final pointer = _pointer;
    if (pointer != null) {
      _updateAutoscroll(pointer);
    }
  }

  void _endDrag() {
    _stopAutoscroll();
    if (!mounted || _draggingBoardId == null) {
      return;
    }
    setState(() {
      _draggingBoardId = null;
    });
  }

  void _updateAutoscroll(Offset global) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) {
      _stopAutoscroll();
      return;
    }
    final local = box.globalToLocal(global);
    final size = box.size;
    if (local.dx < 0 || local.dx > size.width) {
      _stopAutoscroll();
      return;
    }
    final int zone;
    if (local.dy <= _autoscrollEdge) {
      zone = -1;
    } else if (local.dy >= size.height - _autoscrollEdge) {
      zone = 1;
    } else {
      zone = 0;
    }
    if (zone == 0) {
      _stopAutoscroll();
      return;
    }
    _autoscrollDelta = zone * _autoscrollStep;
    _autoscrollTimer ??= Timer.periodic(_autoscrollInterval, (_) {
      _nudgeScroll();
    });
  }

  void _nudgeScroll() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions) {
      return;
    }
    final next = (_scrollController.offset + _autoscrollDelta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == _scrollController.offset) {
      return;
    }
    _scrollController.jumpTo(next);
  }

  void _stopAutoscroll() {
    _autoscrollTimer?.cancel();
    _autoscrollTimer = null;
  }

  int _currentIndexOf(UniqueId boardId) {
    return widget.boards.indexWhere((board) => board.id == boardId);
  }

  bool _canAcceptSlot(UniqueId boardId, int slotIndex) {
    final sourceIndex = _currentIndexOf(boardId);
    if (sourceIndex < 0) {
      return false;
    }
    return !isNoOpDrop(
      slotIndex: slotIndex,
      sourceIndex: sourceIndex,
      sameContainer: true,
    );
  }

  void _reorderToSlot(UniqueId boardId, int slotIndex) {
    final sourceIndex = _currentIndexOf(boardId);
    if (sourceIndex < 0) {
      return;
    }
    final targetIndex = targetIndexForSlot(
      slotIndex: slotIndex,
      sourceIndex: sourceIndex,
      sameContainer: true,
    );
    if (targetIndex == sourceIndex) {
      return;
    }
    context.read<BoardsBloc>().add(
      BoardsEvent.reorderRequested(boardId: boardId, targetIndex: targetIndex),
    );
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context)
        .copyWith(dragDevices: _scrollDragDevices);
    const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 320,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
    );
    final Widget scrollChild;
    if (widget.showTodayBoard && widget.boards.isEmpty) {
      scrollChild = CustomScrollView(
        key: _gridKey,
        controller: _scrollController,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (_, _) => const _TodayBoardTile(),
                childCount: 1,
              ),
              gridDelegate: gridDelegate,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('У вас пока нет досок'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          _openCreateBoardDialog(context, widget.ownerId),
                      child: const Text('Создайте первую доску'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      final totalCount = widget.boards.length + (widget.showTodayBoard ? 1 : 0);
      scrollChild = GridView.builder(
        key: _gridKey,
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        gridDelegate: gridDelegate,
        itemCount: totalCount,
        itemBuilder: (context, index) {
          if (widget.showTodayBoard && index == 0) {
            return const _TodayBoardTile();
          }
          final userIndex = widget.showTodayBoard ? index - 1 : index;
          final board = widget.boards[userIndex];
          final boardId = board.id.getOrCrash();
          return _BoardTile(
            ownerId: widget.ownerId,
            board: board,
            sourceIndex: userIndex,
            dimmed: _draggingBoardId == boardId,
            onDragStarted: _beginDrag,
            onDragEnded: _endDrag,
            canAcceptSlot: _canAcceptSlot,
            onReorderToSlot: _reorderToSlot,
          );
        },
      );
    }
    return Listener(
      onPointerDown: _rememberPointer,
      onPointerMove: _rememberPointer,
      child: ScrollConfiguration(
        behavior: behavior,
        child: Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: scrollChild,
        ),
      ),
    );
  }
}

class _TodayBoardTile extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final background = colorFromBoardHex(TodayBoardRules.boardColorHex);
    final foreground = foregroundOnBoardColor(background);

    return Material(
      key: const ValueKey<String>('today-board-tile'),
      color: background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          context.read<AuthBloc>().add(const AuthEvent.failureCleared());
          context.go('/boards/today');
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 48, 16),
              child: Align(
                alignment: Alignment.topLeft,
                child: Text(
                  TodayBoardRules.boardTitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: foreground, fontSize: 18),
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Icon(
                Icons.today_outlined,
                color: foreground.withValues(alpha: 0.85),
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardTile extends StatefulWidget {
  const new({
    required this.ownerId,
    required this.board,
    required this.sourceIndex,
    required this.dimmed,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.canAcceptSlot,
    required this.onReorderToSlot,
  });

  final UniqueId ownerId;
  final Board board;
  final int sourceIndex;
  final bool dimmed;
  final ValueChanged<String> onDragStarted;
  final VoidCallback onDragEnded;
  final bool Function(UniqueId boardId, int slotIndex) canAcceptSlot;
  final void Function(UniqueId boardId, int slotIndex) onReorderToSlot;

  @override
  State<_BoardTile> createState() => _BoardTileState();
}

enum _BoardDropSide { none, before, after }

class _BoardTileState extends State<_BoardTile> {
  _BoardDropSide _hoveredSide = _BoardDropSide.none;

  @override
  void didUpdateWidget(_BoardTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceIndex != widget.sourceIndex ||
        oldWidget.board.id != widget.board.id) {
      _hoveredSide = _BoardDropSide.none;
    }
  }

  void _setHover(_BoardDropSide side, {required bool active}) {
    if (!mounted) {
      return;
    }
    final next = active
        ? side
        : (_hoveredSide == side ? _BoardDropSide.none : _hoveredSide);
    if (next != _hoveredSide) {
      setState(() => _hoveredSide = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final boardId = board.id.getOrCrash();
    final background = colorFromBoardHex(board.color.getOrCrash());
    final foreground = foregroundOnBoardColor(background);
    final primary = Theme.of(context).colorScheme.primary;

    final draggableBody = Draggable<BoardDragData>(
      data: BoardDragData(boardId: board.id),
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        color: background,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 240,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              board.title.getOrCrash(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground, fontSize: 18),
            ),
          ),
        ),
      ),
      onDragStarted: () => widget.onDragStarted(boardId),
      onDragEnd: (_) {
        if (mounted && _hoveredSide != _BoardDropSide.none) {
          setState(() => _hoveredSide = _BoardDropSide.none);
        }
        widget.onDragEnded();
      },
      child: InkWell(
        onTap: () {
          context.read<AuthBloc>().add(const AuthEvent.failureCleared());
          context.go('/boards/$boardId');
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 48, 16),
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(
              board.title.getOrCrash(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground, fontSize: 18),
            ),
          ),
        ),
      ),
    );

    final menuButton = Positioned(
      top: 8,
      right: 4,
      child: PopupMenuButton<BoardMenuAction>(
        tooltip: 'Действия с доской',
        iconColor: foreground,
        onSelected: (action) {
          final bloc = context.read<BoardsBloc>();
          switch (action) {
            case BoardMenuAction.rename:
              unawaited(
                showRenameBoardDialog(
                  context,
                  ownerId: widget.ownerId,
                  board: board,
                ).then(
                  (succeeded) => _clearReorderFailureOnSuccess(bloc, succeeded),
                ),
              );
            case BoardMenuAction.changeColor:
              unawaited(
                showChangeBoardColorDialog(
                  context,
                  ownerId: widget.ownerId,
                  board: board,
                ).then(
                  (succeeded) => _clearReorderFailureOnSuccess(bloc, succeeded),
                ),
              );
            case BoardMenuAction.delete:
              unawaited(
                showDeleteBoardDialog(
                  context,
                  ownerId: widget.ownerId,
                  boardId: board.id,
                ).then(
                  (succeeded) => _clearReorderFailureOnSuccess(bloc, succeeded),
                ),
              );
          }
        },
        itemBuilder: (_) => buildBoardMenuItems(),
      ),
    );

    final cardWidget = Material(
      key: ValueKey<String>(boardId),
      color: background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [draggableBody, menuButton]),
    );

    return Opacity(
      opacity: widget.dimmed ? 0.4 : 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          cardWidget,
          Positioned.fill(
            child: Row(
              children: [
                Expanded(
                  child: _BoardHalfTarget(
                    targetKey: boardDropBeforeKey(boardId),
                    slotIndex: widget.sourceIndex,
                    canAccept: widget.canAcceptSlot,
                    onHoverChanged: (active) =>
                        _setHover(_BoardDropSide.before, active: active),
                    onAccept: (data) {
                      _setHover(_BoardDropSide.before, active: false);
                      widget.onReorderToSlot(data.boardId, widget.sourceIndex);
                    },
                  ),
                ),
                Expanded(
                  child: _BoardHalfTarget(
                    targetKey: boardDropAfterKey(boardId),
                    slotIndex: widget.sourceIndex + 1,
                    canAccept: widget.canAcceptSlot,
                    onHoverChanged: (active) =>
                        _setHover(_BoardDropSide.after, active: active),
                    onAccept: (data) {
                      _setHover(_BoardDropSide.after, active: false);
                      widget.onReorderToSlot(
                        data.boardId,
                        widget.sourceIndex + 1,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (_hoveredSide == _BoardDropSide.before)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: DecoratedBox(
                key: boardInsertionIndicatorKey,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          if (_hoveredSide == _BoardDropSide.after)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: DecoratedBox(
                key: boardInsertionIndicatorKey,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BoardHalfTarget extends StatelessWidget {
  const new({
    required this.targetKey,
    required this.slotIndex,
    required this.canAccept,
    required this.onHoverChanged,
    required this.onAccept,
  });

  final Key targetKey;
  final int slotIndex;
  final bool Function(UniqueId boardId, int slotIndex) canAccept;
  final ValueChanged<bool> onHoverChanged;
  final ValueChanged<BoardDragData> onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<BoardDragData>(
      key: targetKey,
      onWillAcceptWithDetails: (details) {
        final accept = canAccept(details.data.boardId, slotIndex);
        onHoverChanged(accept);
        return accept;
      },
      onLeave: (_) => onHoverChanged(false),
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (_, _, _) => const SizedBox.expand(),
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

void _clearReorderFailureOnSuccess(BoardsBloc bloc, bool? succeeded) {
  if ((succeeded ?? false) && !bloc.isClosed) {
    bloc.add(const BoardsEvent.reorderFailureCleared());
  }
}

void _openCreateBoardDialog(BuildContext context, UniqueId ownerId) {
  final bloc = context.read<BoardsBloc>();
  final service = context.read<BoardsService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => CreateBoardDialog(
        onSubmit: ({required title, required colorHex}) => service.createBoard(
          ownerId: ownerId,
          title: title,
          colorHex: colorHex,
        ),
      ),
    ).then((succeeded) => _clearReorderFailureOnSuccess(bloc, succeeded)),
  );
}
