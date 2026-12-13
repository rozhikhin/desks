import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/widgets/color_picker_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/delete_confirm_dialog.dart';
import 'package:desks/features/kanban/presentation/widgets/rename_board_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;

/// Opens «Переименовать доску» using [BoardsService] from context.
Future<bool?> showRenameBoardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required Board board,
}) {
  final service = context.read<BoardsService>();
  return showDialog<bool>(
    context: context,
    builder: (_) => RenameBoardDialog(
      initialTitle: board.title.getOrCrash(),
      onSubmit: (title) => service.renameBoard(
        ownerId: ownerId,
        boardId: board.id,
        title: title,
      ),
    ),
  );
}

/// Opens «Цвет доски» using [BoardsService] from context.
Future<bool?> showChangeBoardColorDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required Board board,
}) {
  final service = context.read<BoardsService>();
  return showDialog<bool>(
    context: context,
    builder: (_) => ColorPickerDialog(
      title: 'Цвет доски',
      initialColorHex: board.color.getOrCrash(),
      allowReset: false,
      onSubmit: (colorHex) => service.updateBoardColor(
        ownerId: ownerId,
        boardId: board.id,
        colorHex: colorHex!,
      ),
    ),
  );
}

/// Opens «Удалить доску?» using [BoardsService] from context.
Future<bool?> showDeleteBoardDialog(
  BuildContext context, {
  required UniqueId ownerId,
  required UniqueId boardId,
}) {
  final service = context.read<BoardsService>();
  return showDialog<bool>(
    context: context,
    builder: (_) => DeleteConfirmDialog(
      title: 'Удалить доску?',
      message:
          'Доска и все её колонки и карточки будут удалены без '
          'возможности восстановления.',
      onConfirm: () => service.deleteBoard(ownerId: ownerId, boardId: boardId),
    ),
  );
}

/// Opens «Удалить карточку?» with the exact OpenSpec confirmation copy.
Future<bool?> showDeleteCardDialog(
  BuildContext context, {
  required Future<Either<KanbanFailure, Unit>> Function() onConfirm,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => DeleteConfirmDialog(
      title: 'Удалить карточку?',
      message: 'Карточка будет удалена без возможности восстановления.',
      onConfirm: onConfirm,
    ),
  );
}
