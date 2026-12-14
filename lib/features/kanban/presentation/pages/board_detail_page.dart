import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:desks/features/kanban/presentation/board_palette.dart';
import 'package:desks/features/kanban/presentation/kanban_failure_mapper.dart';
import 'package:desks/features/kanban/presentation/widgets/board_columns.dart';
import 'package:desks/features/kanban/presentation/widgets/card_transfer_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/color_picker_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/create_card_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/create_list_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/delete_confirm_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/edit_card_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_dialogs.dart';
import 'package:desks/features/kanban/presentation/widgets/kanban_menu_items.dart';
import 'package:desks/features/kanban/presentation/widgets/rename_list_dialog.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show unit;
import 'package:go_router/go_router.dart';

/// Open board for `/boards/:boardId`.
class BoardDetailPage extends StatelessWidget {
  /// [boardId] is the path segment of `/boards/:boardId`.
  const new({required this.boardId, super.key});

  /// Identifier from the route. Validated with [UniqueId.fromUniqueString].
  final String boardId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return switch (auth) {
      AuthAuthenticated(:final user) =>
        UniqueId.fromUniqueString(boardId).match(
          (_) => const _InvalidBoardRedirect(),
          (validBoardId) => BlocProvider(
            key: ValueKey<String>('${user.id.getOrCrash()}:$boardId'),
            create: (context) {
              return BoardDetailBloc(context.read<BoardDetailService>())..add(
                BoardDetailEvent.started(
                  ownerId: user.id,
                  boardId: validBoardId,
                ),
              );
            },
            child: _BoardDetailView(ownerId: user.id, boardId: validBoardId),
          ),
        ),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }
}

class _InvalidBoardRedirect extends StatefulWidget {
  const new();

  @override
  State<_InvalidBoardRedirect> createState() => _InvalidBoardRedirectState();
}

class _InvalidBoardRedirectState extends State<_InvalidBoardRedirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/boards');
      }
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

bool _shouldLeaveBoard(BoardDetailState state) {
  return state.notFound || state.boardDeleted;
}

class _BoardDetailView extends StatelessWidget {
  const new({required this.ownerId, required this.boardId});

  final UniqueId ownerId;
  final UniqueId boardId;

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
      child: _BoardDetailScaffold(ownerId: ownerId, boardId: boardId),
    );
  }
}

class _BoardDetailScaffold extends StatelessWidget {
  const new({required this.ownerId, required this.boardId});

  final UniqueId ownerId;
  final UniqueId boardId;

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
        final titleTextStyle = foreground == null
            ? null
            : Theme.of(context).appBarTheme.titleTextStyle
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
            title: Text(detail?.board.title.getOrCrash() ?? ''),
            actions: [
              if (detail != null)
                PopupMenuButton<BoardMenuAction>(
                  key: const Key('board_menu_button'),
                  tooltip: 'Действия с доской',
                  icon: const Icon(Icons.more_horiz),
                  iconColor: foreground,
                  onSelected: (action) {
                    final bloc = context.read<BoardDetailBloc>();
                    switch (action) {
                      case BoardMenuAction.rename:
                        unawaited(
                          showRenameBoardDialog(
                            context,
                            ownerId: ownerId,
                            board: detail.board,
                          ).then(
                            (succeeded) =>
                                _clearMoveFailureOnSuccess(bloc, succeeded),
                          ),
                        );
                      case BoardMenuAction.changeColor:
                        unawaited(
                          showChangeBoardColorDialog(
                            context,
                            ownerId: ownerId,
                            board: detail.board,
                          ).then(
                            (succeeded) =>
                                _clearMoveFailureOnSuccess(bloc, succeeded),
                          ),
                        );
                      case BoardMenuAction.delete:
                        unawaited(
                          showDeleteBoardDialog(
                            context,
                            ownerId: ownerId,
                            boardId: boardId,
                          ).then((confirmed) {
                            if ((confirmed ?? false) && !bloc.isClosed) {
                              bloc.add(
                                const BoardDetailEvent.boardDeletedMarked(),
                              );
                            }
                          }),
                        );
                    }
                  },
                  itemBuilder: (_) => buildBoardMenuItems(),
                ),
              AppMenuButton(iconColor: foreground),
            ],
          ),
          body: _BoardDetailBody(
            ownerId: ownerId,
            boardId: boardId,
            state: state,
          ),
        );
      },
    );
  }
}

class _BoardDetailBody extends StatelessWidget {
  const new({
    required this.ownerId,
    required this.boardId,
    required this.state,
  });

  final UniqueId ownerId;
  final UniqueId boardId;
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
              ? _EmptyBoard(
                  onAdd: () => _openCreateListDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                  ),
                )
              : BoardColumns(
                  lists: detail.lists,
                  onAddList: () => _openCreateListDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                  ),
                  onAddCard: (listId) => _openCreateCardDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    listId: listId,
                  ),
                  onRenameList: (list) => _openRenameListDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    list: list,
                  ),
                  onChangeListColor: (list) => _openChangeListColorDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    list: list,
                  ),
                  onDeleteList: (list) => _openDeleteListDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    list: list,
                  ),
                  onOpenCard: (card) => _openEditCardDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    card: card,
                  ),
                  onChangeCardColor: (card) => _openChangeCardColorDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    card: card,
                  ),
                  onMoveCardToBoard: (card) => _openMoveCardDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    card: card,
                  ),
                  onCopyCard: (card) => _openCopyCardDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    card: card,
                  ),
                  onDeleteCard: (card) => _openDeleteCardDialog(
                    context,
                    ownerId: ownerId,
                    boardId: boardId,
                    card: card,
                  ),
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

void _clearMoveFailureOnSuccess(BoardDetailBloc bloc, bool? succeeded) {
  if ((succeeded ?? false) && !bloc.isClosed) {
    bloc.add(const BoardDetailEvent.moveFailureCleared());
  }
}

void _openCreateListDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => CreateListDialog(
        onSubmit: (title) => detailService.createList(
          ownerId: ownerId,
          boardId: boardId,
          title: title,
        ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openRenameListDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required BoardList list,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => RenameListDialog(
        list: list,
        onSubmit: (title) => detailService.renameList(
          ownerId: ownerId,
          boardId: boardId,
          listId: list.id,
          title: title,
        ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openChangeListColorDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required BoardList list,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => ColorPickerDialog(
        title: 'Цвет колонки',
        initialColorHex: list.color?.getOrCrash(),
        allowReset: true,
        onSubmit: (colorHex) => detailService.updateListColor(
          ownerId: ownerId,
          boardId: boardId,
          listId: list.id,
          colorHex: colorHex,
        ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openDeleteListDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required BoardList list,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => DeleteConfirmDialog(
        title: 'Удалить колонку?',
        message:
            'Колонка и все карточки внутри неё будут удалены без '
            'возможности восстановления.',
        onConfirm: () => detailService.deleteList(
          ownerId: ownerId,
          boardId: boardId,
          listId: list.id,
        ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openCreateCardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required UniqueId listId,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => CreateCardDialog(
        onSubmit:
            ({
              required title,
              required description,
              checklistItems = const <ChecklistItemInput>[],
            }) => detailService.createCard(
              ownerId: ownerId,
              boardId: boardId,
              listId: listId,
              title: title,
              description: description,
              checklistItems: checklistItems,
            ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

KanbanCard? _findCardInDetail(BoardDetail? detail, UniqueId cardId) {
  if (detail == null) {
    return null;
  }
  for (final column in detail.lists) {
    for (final item in column.cards) {
      if (item.id == cardId) {
        return item;
      }
    }
  }
  return null;
}

void _openEditCardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required KanbanCard card,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  final liveCard = _findCardInDetail(bloc.state.detail, card.id) ?? card;
  final cardStream = bloc.stream.map(
    (state) => _findCardInDetail(state.detail, card.id),
  );
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => EditCardDialog(
        card: liveCard,
        cardStream: cardStream,
        onUpdate: ({required title, required description}) =>
            detailService.updateCard(
              ownerId: ownerId,
              boardId: boardId,
              cardId: card.id,
              title: title,
              description: description,
            ),
        onDelete: () => detailService.deleteCard(
          ownerId: ownerId,
          boardId: boardId,
          cardId: card.id,
        ),
        onAddChecklistItem: (title) async {
          final res = await detailService.addChecklistItem(
            ownerId: ownerId,
            boardId: boardId,
            cardId: card.id,
            title: title,
          );
          _clearMoveFailureOnSuccess(bloc, res.isRight());
          return res;
        },
        onToggleChecklistItem: ({required itemId, required isCompleted}) async {
          final res = await detailService.toggleChecklistItem(
            ownerId: ownerId,
            boardId: boardId,
            cardId: card.id,
            itemId: itemId,
            isCompleted: isCompleted,
          );
          _clearMoveFailureOnSuccess(bloc, res.isRight());
          return res;
        },
        onUpdateChecklistItemTitle: ({required itemId, required title}) async {
          final res = await detailService.updateChecklistItemTitle(
            ownerId: ownerId,
            boardId: boardId,
            cardId: card.id,
            itemId: itemId,
            title: title,
          );
          _clearMoveFailureOnSuccess(bloc, res.isRight());
          return res;
        },
        onDeleteChecklistItem: (itemId) async {
          final res = await detailService.deleteChecklistItem(
            ownerId: ownerId,
            boardId: boardId,
            cardId: card.id,
            itemId: itemId,
          );
          _clearMoveFailureOnSuccess(bloc, res.isRight());
          return res;
        },
        onReorderChecklistItem:
            ({required itemId, required targetIndex}) async {
              final res = await detailService.reorderChecklistItems(
                ownerId: ownerId,
                boardId: boardId,
                cardId: card.id,
                itemId: itemId,
                targetIndex: targetIndex,
              );
              _clearMoveFailureOnSuccess(bloc, res.isRight());
              return res;
            },
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openChangeCardColorDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required KanbanCard card,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => ColorPickerDialog(
        title: 'Цвет карточки',
        initialColorHex: card.color?.getOrCrash(),
        allowReset: true,
        onSubmit: (colorHex) => detailService.updateCardColor(
          ownerId: ownerId,
          boardId: boardId,
          cardId: card.id,
          colorHex: colorHex,
        ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openDeleteCardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required KanbanCard card,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDeleteCardDialog(
      context,
      onConfirm: () => detailService.deleteCard(
        ownerId: ownerId,
        boardId: boardId,
        cardId: card.id,
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openMoveCardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required KanbanCard card,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => CardTransferDialog(
        mode: CardTransferMode.move,
        currentBoardId: boardId,
        currentListId: card.listId,
        loadTargets: () => detailService.listBoardsWithLists(ownerId),
        onSubmit: ({required targetBoardId, required targetListId}) =>
            detailService.moveCardToBoard(
              ownerId: ownerId,
              sourceBoardId: boardId,
              cardId: card.id,
              targetBoardId: targetBoardId,
              targetListId: targetListId,
            ),
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}

void _openCopyCardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
  required KanbanCard card,
}) {
  final bloc = context.read<BoardDetailBloc>();
  final detailService = context.read<BoardDetailService>();
  unawaited(
    showDialog<bool>(
      context: context,
      builder: (_) => CardTransferDialog(
        mode: CardTransferMode.copy,
        currentBoardId: boardId,
        currentListId: card.listId,
        loadTargets: () => detailService.listBoardsWithLists(ownerId),
        onSubmit: ({required targetBoardId, required targetListId}) async {
          final result = await detailService.copyCard(
            ownerId: ownerId,
            sourceBoardId: boardId,
            cardId: card.id,
            targetBoardId: targetBoardId,
            targetListId: targetListId,
          );
          return result.map((_) => unit);
        },
      ),
    ).then((succeeded) => _clearMoveFailureOnSuccess(bloc, succeeded)),
  );
}
