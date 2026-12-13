import 'dart:async';

import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show Either;

/// Modal confirmation dialog before replacing the active `app.db` with a
/// selected backup file.
///
/// Blocks dismissal (`Escape` and «Отмена») while restore is running.
class RestoreConfirmDialog extends StatefulWidget {
  /// [fileName] is shown in the confirmation body; [onConfirm] executes the
  /// restore operation and returns `Either<BackupFailure, RestoreResult>`.
  const new({required this.fileName, required this.onConfirm, super.key});

  /// Basename of the selected backup file.
  final String fileName;

  /// Invoked when the user confirms replacement.
  final Future<Either<BackupFailure, RestoreResult>> Function() onConfirm;

  @override
  State<RestoreConfirmDialog> createState() => _RestoreConfirmDialogState();
}

class _RestoreConfirmDialogState extends State<RestoreConfirmDialog> {
  var _isSubmitting = false;
  BackupFailure? _failure;

  Future<void> _confirm() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    final result = await widget.onConfirm();
    if (!mounted) {
      return;
    }

    result.match(
      (failure) {
        setState(() {
          _isSubmitting = false;
          _failure = failure;
        });
      },
      (restoreResult) {
        Navigator.of(context).pop(restoreResult);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentFailure = _failure;
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Text('Восстановить базу данных?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Текущая база данных (учётные записи, доски, колонки, '
                'карточки и настройки) будет заменена содержимым выбранной '
                'резервной копии (${widget.fileName}). Перед заменой '
                'приложение автоматически сохранит защитную копию текущей '
                'базы.',
              ),
              if (currentFailure != null) ...[
                const SizedBox(height: 12),
                Text(
                  mapBackupFailureToMessage(currentFailure),
                  style: TextStyle(color: colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            key: const Key('restore_confirm_button'),
            onPressed: _isSubmitting ? null : () => unawaited(_confirm()),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: _isSubmitting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onError,
                    ),
                  )
                : const Text('Восстановить'),
          ),
        ],
      ),
    );
  }
}
