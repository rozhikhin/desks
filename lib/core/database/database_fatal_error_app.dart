import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Builder for an optional recovery card rendered inside
/// [DatabaseFatalErrorApp].
typedef FatalRestoreSectionBuilder = Widget Function(
  BuildContext dialogContext,
  ValueChanged<String> onRecovered,
);

/// Builder that constructs the replacement root app widget once recovery
/// succeeds and [restoredFileName] should be surfaced to the user.
typedef FatalRecoveredAppBuilder = Widget Function(String restoredFileName);

/// Standalone window shown when startup fails before the app can run, or when
/// even a restore rollback fails at runtime.
///
/// Does not mount a router or feature modules directly. When
/// [databaseUnmodified] is true, `app.db` was left untouched. When
/// [restoreSectionBuilder] and a known `dbPath` are supplied (and [failure] is
/// not [DatabaseOpenFailed]), renders an optional recovery card.
class DatabaseFatalErrorApp extends StatefulWidget {
  /// Russian fatal screen with diagnostic details and optional restore UI.
  const new({
    this.failure,
    this.dbPath,
    this.logPath,
    this.errorType,
    this.databaseUnmodified = true,
    this.restoreSectionBuilder,
    this.buildRecoveredApp,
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

  /// False when the failure occurred after opening or modifying `AppDatabase`.
  final bool databaseUnmodified;

  /// Optional recovery section rendered when `dbPath` is resolved and
  /// [failure] is not [DatabaseOpenFailed].
  final FatalRestoreSectionBuilder? restoreSectionBuilder;

  /// Optional root app builder invoked after [restoreSectionBuilder] reports a
  /// completed recovery via `onRecovered`.
  final FatalRecoveredAppBuilder? buildRecoveredApp;

  @override
  State<DatabaseFatalErrorApp> createState() => _DatabaseFatalErrorAppState();
}

class _DatabaseFatalErrorAppState extends State<DatabaseFatalErrorApp> {
  String? _recoveredFileName;

  @override
  Widget build(BuildContext context) {
    final recoveredFile = _recoveredFileName;
    final recoveredAppBuilder = widget.buildRecoveredApp;
    if (recoveredFile != null && recoveredAppBuilder != null) {
      return recoveredAppBuilder(recoveredFile);
    }

    final headline = widget.databaseUnmodified
        ? 'Не удалось открыть данные. Файл базы не изменён.'
        : 'Не удалось запустить приложение.';
    final details = _describeFailure(widget.failure);
    final resolvedDbPath = widget.dbPath ?? _dbPathFromFailure(widget.failure);
    final resolvedErrorType = widget.errorType;
    final resolvedLogPath = widget.logPath;
    final canRestore =
        widget.restoreSectionBuilder != null &&
        resolvedDbPath != null &&
        widget.failure is! DatabaseOpenFailed;

    return MaterialApp(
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
                    Builder(
                      builder: (dialogContext) => widget.restoreSectionBuilder!(
                        dialogContext,
                        (restoredFileName) {
                          if (!mounted) {
                            return;
                          }
                          setState(() {
                            _recoveredFileName = restoredFileName;
                          });
                        },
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
