import 'dart:io';

import 'package:desks/core/logging/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

void main() {
  group('AppLogger', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('app_logger_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('noop logger has null path and does not throw', () {
      const logger = AppLogger.noop();
      expect(logger.logFilePath, isNull);

      logger
        ..info('ignored')
        ..warning('ignored', StateError('w'), StackTrace.current)
        ..error('ignored', StateError('e'), StackTrace.current);
    });

    test('forPlatform resolves XDG_STATE_HOME for release and dev modes', () {
      final release = AppLogger.forPlatform(
        isReleaseMode: true,
        environment: {'XDG_STATE_HOME': '/var/tmp/state', 'HOME': '/home/u'},
      );
      expect(release.logFilePath, '/var/tmp/state/ru.itwk.desks/desks.log');

      final dev = AppLogger.forPlatform(environment: {'HOME': '/home/u'});
      expect(
        dev.logFilePath,
        '/home/u/.local/state/ru.itwk.desks.dev/desks.log',
      );

      final blankXdg = AppLogger.forPlatform(
        isReleaseMode: true,
        environment: {'XDG_STATE_HOME': '   ', 'HOME': '/home/u'},
      );
      expect(
        blankXdg.logFilePath,
        '/home/u/.local/state/ru.itwk.desks/desks.log',
      );
    });

    test('writes info, warning, error with stackTrace and redacts secrets', () {
      final logFile = File(path.join(tempDir.path, 'nested', 'desks.log'));
      AppLogger(
          logFile: logFile,
          clock: () => DateTime.utc(2026, 12, 12, 10, 20, 30),
        )
        ..info('startup ok')
        ..warning('minor issue', const FormatException('bad input'))
        ..error(
          'auth failed password=MySecretValue '
          r'hash=pbkdf2_sha256$100000$AAAA$BBBB',
          StateError('password: AnotherSecret'),
          StackTrace.fromString('#0 main (package:desks/main.dart:1)'),
        );

      final content = logFile.readAsStringSync();
      expect(content, contains('[2026-12-12T10:20:30.000Z] [INFO] startup ok'));
      expect(content, contains('[WARN] minor issue'));
      expect(content, contains('FormatException: bad input'));
      expect(content, contains('[ERROR] auth failed password= *** hash=***'));
      expect(content, contains('StateError: Bad state: password: ***'));
      expect(content, contains('#0 main (package:desks/main.dart:1)'));
      expect(content, isNot(contains('MySecretValue')));
      expect(content, isNot(contains('AnotherSecret')));
      expect(content, isNot(contains(r'pbkdf2_sha256$100000$AAAA$BBBB')));
    });

    test('rotates log files when maxBytes is reached', () {
      final logFile = File(path.join(tempDir.path, 'desks.log'));
      AppLogger(
          logFile: logFile,
          maxBytes: 60,
          maxBackups: 2,
          clock: () => DateTime.utc(2026, 12, 12, 10),
        )
        ..info('first message long enough to exceed 60 bytes limit')
        ..info('second message triggers rotation to .1')
        ..info('third message rotates .1 to .2')
        ..info('fourth message drops oldest backup beyond maxBackups');

      final active = logFile.readAsStringSync();
      final backup1 = File('${logFile.path}.1').readAsStringSync();
      final backup2 = File('${logFile.path}.2').readAsStringSync();
      expect(active, contains('fourth message'));
      expect(backup1, contains('third message'));
      expect(backup2, contains('second message'));
      expect(File('${logFile.path}.3').existsSync(), isFalse);
    });

    test('does not throw when parent path is a regular file', () {
      final blocker = File(path.join(tempDir.path, 'blocker'))
        ..writeAsStringSync('file');
      final logger = AppLogger(
        logFile: File(path.join(blocker.path, 'desks.log')),
      );

      expect(
        () => logger.error('cannot write', StateError('boom')),
        returnsNormally,
      );
    });
  });
}
