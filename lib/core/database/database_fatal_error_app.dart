import 'dart:async';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_reload_controller.dart';
import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:desks/features/settings/domain/restore_result.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:desks/features/settings/presentation/widgets/restore_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fpdart/fpdart.dart' show Either, Left;
import 'package:path/path.dart' as path;

/// Callback invoked from [DatabaseFatalErrorApp] when the user restores a
/// verified backup file to recover from a fatal startup database error.
typedef FatalRestoreCallback =
    Future<Either<BackupFailure, RestoreResult>> Function(
      BackupFilePath backupFilePath,
    );

/// Standalone window shown when startup fails before the app can run.
///
/// Does not mount a router or the session bloc. When [databaseUnmodified] is
/// true, `app.db` was left untouched. When [onRestoreFromBackup] and a known
/// `dbPath` are supplied, offers in-app recovery from a backup file.
class DatabaseFatalErrorApp extends StatefulWidget {
  /// Russian fatal screen with diagnostic details and optional restore UI.
  const new({
    this.failure,
    this.dbPath,
    this.logPath,
    this.errorType,
    this.databaseUnmodified = true,
    this.onRestoreFromBackup,
    this.filePicker,
    this.reloadController,
    super.key,
  });

  /// Specific bootstrap failure when startup stopped in `DatabaseBootstrap`.
  final DatabaseBootstrapFailure? failure;

  /// Path to `app.db` resolved for this build mode, if known.
  final String? dbPath;

  /// Path to the diagnostic log file, if enabled.
  final String? logPath;

  /// Runtime type name of an unexpected startup exception/error.
  final String? errorType;

  /// False when the failure occurred after opening `AppDatabase`.
  final bool databaseUnmodified;

  /// Optional recovery callback enabled when `dbPath` is resolved.
  final FatalRestoreCallback? onRestoreFromBackup;

  /// Native file picker used on the fatal screen.
  final IBackupFilePicker? filePicker;

  /// Controller passed to [DesksApp] after successful recovery.
  final AppReloadController? reloadController;

  @override
  State<DatabaseFatalErrorApp> createState() => _DatabaseFatalErrorAppState();
}

class _DatabaseFatalErrorAppState extends State<DatabaseFatalErrorApp> {
  final TextEditingController _restoreController = TextEditingController();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  String? _fieldError;
  BackupFailure? _restoreFailure;
  String? _pickerWarning;
  var _isBusy = false;
  String? _recoveredFileName;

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
    final dbPath = widget.dbPath ?? _dbPathFromFailure(widget.failure);
    final initialDir = _restoreController.text.trim().isNotEmpty
        ? path.dirname(_restoreController.text.trim())
        : (dbPath != null ? path.dirname(dbPath) : null);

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

  Future<void> _promptRestore() async {
    final onRestore = widget.onRestoreFromBackup;
    if (onRestore == null || _isBusy) {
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
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) {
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
      context: navContext,
      barrierDismissible: false,
      builder: (_) => RestoreConfirmDialog(
        fileName: path.basename(normalized),
        onConfirm: () async {
          setState(() => _isBusy = true);
          try {
            final outcome = await onRestore(validPath);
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
      _recoveredFileName = path.basename(result.sourceFilePath);
    });
  }

  @override
  Widget build(BuildContext context) {
    final recoveredFile = _recoveredFileName;
    if (recoveredFile != null) {
      return DesksApp(
        reloadController: widget.reloadController,
        initialRestoredFileName: recoveredFile,
      );
    }

    final headline = widget.databaseUnmodified
        ? 'Не удалось открыть данные. Файл базы не изменён.'
        : 'Не удалось запустить приложение.';
    final details = _describeFailure(widget.failure);
    final resolvedDbPath = widget.dbPath ?? _dbPathFromFailure(widget.failure);
    final resolvedErrorType = widget.errorType;
    final resolvedLogPath = widget.logPath;
    final canRestore =
        widget.onRestoreFromBackup != null && resolvedDbPath != null;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Доски',
      theme: AppTheme.light(),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(headline, textAlign: TextAlign.center),
                  if (details != null) ...[
                    const SizedBox(height: 12),
                    Text(details, textAlign: TextAlign.center),
                  ],
                  if (details == null && resolvedErrorType != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Тип ошибки: $resolvedErrorType',
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (resolvedDbPath != null) ...[
                    const SizedBox(height: 12),
                    SelectableText(
                      'Файл базы: $resolvedDbPath',
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (resolvedLogPath != null) ...[
                    const SizedBox(height: 8),
                    SelectableText(
                      'Журнал ошибок: $resolvedLogPath',
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (canRestore) ...[
                    const SizedBox(height: 24),
                    Card.outlined(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Восстановление из резервной копии',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Выберите проверенную резервную копию, чтобы '
                              'восстановить базу данных. Повреждённый файл '
                              'будет предварительно сохранён рядом с app.db.',
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextField(
                                    key: const Key(
                                      'fatal_restore_file_path_field',
                                    ),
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
                                      key: const Key(
                                        'fatal_restore_pick_file_button',
                                      ),
                                      onPressed: _isBusy
                                          ? null
                                          : () => unawaited(_pickFile()),
                                      icon: const Icon(
                                        Icons.file_open_outlined,
                                      ),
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
                                    : () => unawaited(_promptRestore()),
                                icon: const Icon(Icons.restore),
                                label: const Text('Восстановить базу данных'),
                              ),
                            ),
                            if (_pickerWarning != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _pickerWarning!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                            if (_restoreFailure != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                mapBackupFailureToMessage(_restoreFailure!),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _describeFailure(DatabaseBootstrapFailure? failure) {
  if (failure == null) {
    return null;
  }
  return switch (failure) {
    DatabaseOpenFailed() =>
      'Причина: файл или каталог базы недоступен (права доступа или '
          'блокировка). Проверьте права доступа и закройте другие копии '
          'приложения.',
    DatabaseCorrupted(:final message) =>
      message.contains('empty')
          ? 'Причина: файл базы пуст (0 байт). Переместите повреждённый файл '
                'и восстановите данные из резервной копии.'
          : 'Причина: файл базы повреждён или имеет неподдерживаемый формат. '
                'Сделайте копию файла и восстановите из резервной копии.',
    DatabaseBackupFailed(:final backupPath) =>
      'Причина: не удалось создать резервную копию перед обновлением схемы '
          '($backupPath). Проверьте свободное место на диске и права на '
          'запись.',
    DatabaseMigrationFailed(:final fromVersion, :final toVersion) =>
      'Причина: сбой обновления схемы базы (v$fromVersion → v$toVersion). '
          'Резервная копия сохранена рядом с файлом базы.',
    DatabaseUnsupportedSchemaVersion(
      :final userVersion,
      :final targetSchemaVersion,
    ) =>
      'Причина: база создана более новой версией приложения '
          '(v$userVersion, текущая v$targetSchemaVersion). Обновите Desks.',
  };
}

String? _dbPathFromFailure(DatabaseBootstrapFailure? failure) {
  if (failure == null) {
    return null;
  }
  return switch (failure) {
    DatabaseOpenFailed(:final dbPath) ||
    DatabaseCorrupted(:final dbPath) ||
    DatabaseBackupFailed(:final dbPath) ||
    DatabaseMigrationFailed(:final dbPath) ||
    DatabaseUnsupportedSchemaVersion(:final dbPath) => dbPath,
  };
}
