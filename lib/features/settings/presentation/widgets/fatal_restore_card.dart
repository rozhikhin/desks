import 'dart:async';

import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:desks/features/settings/presentation/widgets/restore_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show Either, Left;
import 'package:path/path.dart' as path;

/// Callback invoked from [FatalRestoreCard] when the user restores a verified
/// backup file to recover from a fatal startup or swap database error.
typedef FatalRestoreCallback =
    Future<Either<BackupFailure, RestoreResult>> Function(
      BackupFilePath backupFilePath,
    );

/// Self-contained emergency recovery card rendered inside
/// `DatabaseFatalErrorApp` so core database UI stays decoupled from settings.
class FatalRestoreCard extends StatefulWidget {
  /// Requires the resolved [dbPath] and recovery action [onRestoreFromBackup].
  const new({
    required this.dbPath,
    required this.onRestoreFromBackup,
    required this.onRecovered,
    this.filePicker,
    super.key,
  });

  /// Resolved path to `app.db` on disk.
  final String dbPath;

  /// Executes restore + recovery bootstrap when confirmed by the user.
  final FatalRestoreCallback onRestoreFromBackup;

  /// Invoked with the restored backup file basename upon full recovery.
  final ValueChanged<String> onRecovered;

  /// Optional native backup file picker.
  final IBackupFilePicker? filePicker;

  @override
  State<FatalRestoreCard> createState() => _FatalRestoreCardState();
}

class _FatalRestoreCardState extends State<FatalRestoreCard> {
  final TextEditingController _restoreController = TextEditingController();

  String? _fieldError;
  BackupFailure? _restoreFailure;
  String? _pickerWarning;
  var _isBusy = false;

  @override
  void dispose() {
    _restoreController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final picker = widget.filePicker;
    if (picker == null || _isBusy) {
      return;
    }
    final initialDir = _restoreController.text.trim().isNotEmpty
        ? path.dirname(_restoreController.text.trim())
        : path.dirname(widget.dbPath);

    final picked = await picker.pickBackupFile(initialDirectory: initialDir);
    if (!mounted) {
      return;
    }
    picked.match(
      (failure) {
        setState(() {
          _pickerWarning = mapFilePickerFailureToMessage(failure);
        });
      },
      (selected) {
        if (selected == null || selected.isEmpty) {
          return;
        }
        setState(() {
          _restoreController.text = selected;
          _fieldError = null;
          _restoreFailure = null;
          _pickerWarning = null;
        });
      },
    );
  }

  Future<void> _promptRestore(BuildContext dialogContext) async {
    if (_isBusy) {
      return;
    }
    final candidate = BackupFilePath(_restoreController.text);
    final validPath = candidate.value.fold((failure) {
      final mapped = switch (failure) {
        EmptyValue() => const BackupFailure.emptyRestoreFilePath(),
        _ => const BackupFailure.invalidRestoreFilePath(),
      };
      setState(() {
        _fieldError = mapBackupFailureToMessage(mapped);
        _restoreFailure = null;
        _pickerWarning = null;
      });
      return null;
    }, (_) => candidate);

    if (validPath == null) {
      return;
    }

    final normalized = validPath.getOrCrash();
    _restoreController.text = normalized;
    setState(() {
      _fieldError = null;
      _restoreFailure = null;
      _pickerWarning = null;
    });

    final result = await showDialog<RestoreResult>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (_) => RestoreConfirmDialog(
        fileName: path.basename(normalized),
        onConfirm: () async {
          setState(() => _isBusy = true);
          try {
            final outcome = await widget.onRestoreFromBackup(validPath);
            if (!mounted) {
              return outcome;
            }
            outcome.match((failure) {
              setState(() {
                _isBusy = false;
                _restoreFailure = failure;
              });
            }, (_) {});
            return outcome;
          } on Object {
            if (mounted) {
              setState(() {
                _isBusy = false;
                _restoreFailure = const BackupFailure.restoreFailed();
              });
            }
            return const Left(BackupFailure.restoreFailed());
          }
        },
      ),
    );

    if (!mounted || result == null) {
      return;
    }
    setState(() {
      _isBusy = false;
    });
    widget.onRecovered(path.basename(result.sourceFilePath));
  }

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Восстановление из резервной копии',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Выберите проверенную резервную копию, чтобы восстановить базу '
              'данных. Повреждённый файл будет предварительно сохранён рядом '
              'с app.db.',
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('fatal_restore_file_path_field'),
                    controller: _restoreController,
                    enabled: !_isBusy,
                    decoration: InputDecoration(
                      labelText: 'Файл резервной копии',
                      errorText: _fieldError,
                    ),
                    onChanged: (_) {
                      if (_fieldError != null ||
                          _restoreFailure != null ||
                          _pickerWarning != null) {
                        setState(() {
                          _fieldError = null;
                          _restoreFailure = null;
                          _pickerWarning = null;
                        });
                      }
                    },
                  ),
                ),
                if (widget.filePicker != null) ...[
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: OutlinedButton.icon(
                      key: const Key('fatal_restore_pick_file_button'),
                      onPressed: _isBusy ? null : () => unawaited(_pickFile()),
                      icon: const Icon(Icons.file_open_outlined),
                      label: const Text('Выбрать файл...'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                key: const Key('fatal_restore_button'),
                onPressed: _isBusy
                    ? null
                    : () => unawaited(_promptRestore(context)),
                icon: const Icon(Icons.restore),
                label: const Text('Восстановить базу данных'),
              ),
            ),
            if (_pickerWarning != null) ...[
              const SizedBox(height: 12),
              Text(
                _pickerWarning!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_restoreFailure != null) ...[
              const SizedBox(height: 12),
              Text(
                mapBackupFailureToMessage(_restoreFailure!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
