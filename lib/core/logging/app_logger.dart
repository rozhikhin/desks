import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:path/path.dart' as path;

final RegExp _pbkdf2Pattern = RegExp(r'pbkdf2_sha256\$\S+');
final RegExp _passwordFieldPattern = RegExp(
  r'(confirmPassword|passwordHash|password_hash|password)\s*([:=])\s*([^\s,)\]]+)',
  caseSensitive: false,
);

/// Local rotating file logger with secret redaction.
///
/// Never throws on I/O failures so error reporting cannot mask primary errors.
final class AppLogger {
  /// Creates a logger writing to `logFile`.
  new({
    this._logFile,
    this._maxBytes = 512 * 1024,
    this._maxBackups = 3,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// No-op logger used in tests when file logging is not requested.
  const new noop()
    : _logFile = null,
      _maxBytes = 0,
      _maxBackups = 0,
      _clock = null;

  /// Resolves `$XDG_STATE_HOME/<appId>/desks.log` (or `~/.local/state/...`).
  factory forPlatform({
    bool isReleaseMode = kReleaseMode,
    Map<String, String>? environment,
    int maxBytes = 512 * 1024,
    int maxBackups = 3,
    DateTime Function()? clock,
  }) {
    final env = environment ?? Platform.environment;
    final stateDir = _resolveStateDirectory(env);
    final appId = isReleaseMode ? 'ru.itwk.desks' : 'ru.itwk.desks.dev';
    final filePath = path.join(stateDir, appId, 'desks.log');
    return AppLogger(
      logFile: File(filePath),
      maxBytes: maxBytes,
      maxBackups: maxBackups,
      clock: clock,
    );
  }

  final File? _logFile;
  final int _maxBytes;
  final int _maxBackups;
  final DateTime Function()? _clock;

  /// Absolute path to the active log file, or `null` for [AppLogger.noop].
  String? get logFilePath => _logFile?.path;

  /// Records an informational message.
  void info(String message) {
    _write('INFO', message, null, null);
  }

  /// Records a warning with optional [error] and [stackTrace].
  void warning(String message, [Object? error, StackTrace? stackTrace]) {
    _write('WARN', message, error, stackTrace);
  }

  /// Records an error with optional [error] and [stackTrace].
  void error(String message, [Object? error, StackTrace? stackTrace]) {
    _write('ERROR', message, error, stackTrace);
  }

  void _write(
    String level,
    String message,
    Object? error,
    StackTrace? stackTrace,
  ) {
    final file = _logFile;
    if (file == null) {
      return;
    }
    try {
      final parent = file.parent;
      if (!parent.existsSync()) {
        parent.createSync(recursive: true);
      }
      _rotateIfNeeded(file);

      final now = (_clock ?? DateTime.now)().toUtc().toIso8601String();
      final buffer = StringBuffer()
        ..writeln('[$now] [$level] ${_redact(message)}');
      if (error != null) {
        buffer.writeln('  error: ${error.runtimeType}: ${_redact('$error')}');
      }
      if (stackTrace != null) {
        final trace = stackTrace.toString().trimRight();
        if (trace.isNotEmpty) {
          for (final line in trace.split('\n')) {
            buffer.writeln('  $line');
          }
        }
      }
      file.writeAsStringSync(buffer.toString(), mode: FileMode.append);
    } on Object {
      // Diagnostic logging must never throw or override the original failure.
    }
  }

  void _rotateIfNeeded(File file) {
    if (_maxBytes <= 0) {
      return;
    }
    if (!file.existsSync() || file.lengthSync() < _maxBytes) {
      return;
    }
    if (_maxBackups <= 0) {
      file.deleteSync();
      return;
    }
    final oldest = File('${file.path}.$_maxBackups');
    if (oldest.existsSync()) {
      oldest.deleteSync();
    }
    for (var index = _maxBackups - 1; index >= 1; index--) {
      final source = File('${file.path}.$index');
      if (source.existsSync()) {
        source.renameSync('${file.path}.${index + 1}');
      }
    }
    file.renameSync('${file.path}.1');
  }
}

String _resolveStateDirectory(Map<String, String> env) {
  final xdg = env['XDG_STATE_HOME']?.trim();
  if (xdg != null && xdg.isNotEmpty) {
    return xdg;
  }
  final home = env['HOME']?.trim();
  if (home != null && home.isNotEmpty) {
    return path.join(home, '.local', 'state');
  }
  return Directory.systemTemp.path;
}

String _redact(String input) {
  final maskedHashes = input.replaceAll(_pbkdf2Pattern, '***');
  return maskedHashes.replaceAllMapped(
    _passwordFieldPattern,
    (match) => '${match.group(1)}${match.group(2)} ***',
  );
}
