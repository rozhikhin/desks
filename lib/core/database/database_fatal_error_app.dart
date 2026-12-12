import 'package:desks/core/database/database_bootstrap_failure.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Standalone window shown when startup fails before the app can run.
///
/// Does not mount a router or the session bloc. When [databaseUnmodified] is
/// true, `app.db` was left untouched.
class DatabaseFatalErrorApp extends StatelessWidget {
  /// Russian fatal screen with diagnostic details and recovery guidance.
  const new({
    this.failure,
    this.dbPath,
    this.logPath,
    this.errorType,
    this.databaseUnmodified = true,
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

  @override
  Widget build(BuildContext context) {
    final headline = databaseUnmodified
        ? 'Не удалось открыть данные. Файл базы не изменён.'
        : 'Не удалось запустить приложение.';
    final details = _describeFailure(failure);
    final resolvedDbPath = dbPath ?? _dbPathFromFailure(failure);
    final resolvedErrorType = errorType;
    final resolvedLogPath = logPath;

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
