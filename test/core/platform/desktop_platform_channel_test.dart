import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('ru.itwk.desks/desktop_test');
  const platform = MethodChannelDesktopPlatform(channel: channel);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('openspec/specs/settings/spec.md — MethodChannelDesktopPlatform', () {
    test(
      'Requirement: Переход к документации — opens valid https URL',
      () async {
        MethodCall? captured;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              captured = call;
              return true;
            });

        final opened = await platform.openUrl(
          Uri.parse('https://github.com/rozhikhin/desks'),
        );

        expect(opened, isTrue);
        expect(captured?.method, 'openUrl');
        expect(captured?.arguments, <String, Object?>{
          'url': 'https://github.com/rozhikhin/desks',
        });
      },
    );

    test('rejects non-HTTPS URLs without invoking native channel', () async {
      var invoked = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            invoked = true;
            return true;
          });

      expect(await platform.openUrl(Uri.parse('http://example.com')), isFalse);
      expect(await platform.openUrl(Uri.parse('file:///etc/passwd')), isFalse);
      expect(await platform.openUrl(Uri.parse('https://')), isFalse);
      expect(invoked, isFalse);
    });

    test(
      'returns false when openUrl throws PlatformException or missing',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              throw PlatformException(code: 'OPEN_URL_FAILED', message: 'boom');
            });

        expect(
          await platform.openUrl(
            Uri.parse('https://github.com/rozhikhin/desks'),
          ),
          isFalse,
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);

        expect(
          await platform.openUrl(
            Uri.parse('https://github.com/rozhikhin/desks'),
          ),
          isFalse,
        );
      },
    );

    test(
      'pickDirectory returns chosen path, null on cancel, or failure',
      () async {
        MethodCall? captured;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              captured = call;
              return '/home/alex/backups';
            });

        final picked = await platform.pickDirectory(
          initialDirectory: '  /home/alex  ',
        );
        expect(
          picked,
          const Right<DirectoryPickerFailure, String?>('/home/alex/backups'),
        );
        expect(captured?.method, 'pickDirectory');
        expect(captured?.arguments, <String, Object?>{
          'title': 'Выбор каталога для резервных копий',
          'initialDirectory': '/home/alex',
        });

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async => null);
        expect(
          await platform.pickDirectory(),
          const Right<DirectoryPickerFailure, String?>(null),
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              throw PlatformException(code: 'ERR');
            });
        expect(
          await platform.pickDirectory(),
          const Left<DirectoryPickerFailure, String?>(
            DirectoryPickerFailure.unavailable,
          ),
        );
      },
    );

    test(
      'pickBackupFile returns chosen path, null on cancel, or failure',
      () async {
        MethodCall? captured;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              captured = call;
              return '/home/alex/backups/desks-backup-20261212T200000Z.db';
            });

        final picked = await platform.pickBackupFile(
          initialDirectory: '  /home/alex/backups  ',
        );
        expect(
          picked,
          const Right<FilePickerFailure, String?>(
            '/home/alex/backups/desks-backup-20261212T200000Z.db',
          ),
        );
        expect(captured?.method, 'pickBackupFile');
        expect(captured?.arguments, <String, Object?>{
          'title': 'Выбор файла резервной копии',
          'initialDirectory': '/home/alex/backups',
        });

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async => null);
        expect(
          await platform.pickBackupFile(),
          const Right<FilePickerFailure, String?>(null),
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              throw PlatformException(code: 'ERR');
            });
        expect(
          await platform.pickBackupFile(),
          const Left<FilePickerFailure, String?>(FilePickerFailure.unavailable),
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        expect(
          await platform.pickBackupFile(),
          const Left<FilePickerFailure, String?>(FilePickerFailure.unavailable),
        );
      },
    );
  });
}
