import 'dart:io';

import 'package:desks/core/config/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/settings/spec.md — AppInfo metadata', () {
    test(
      'Requirement: Диалог «О программе» — version matches pubspec.yaml',
      () {
        final pubspec = File('pubspec.yaml').readAsStringSync();
        final match = RegExp(
          r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
          multiLine: true,
        ).firstMatch(pubspec);
        expect(match, isNotNull, reason: 'pubspec.yaml must declare version');
        expect(AppInfo.version, match!.group(1));
      },
    );

    test(
      'Requirement: Переход к документации на GitHub — valid HTTPS MD link',
      () {
        expect(AppInfo.documentationUri.scheme, 'https');
        expect(AppInfo.documentationUri.host, 'github.com');
        expect(
          AppInfo.documentationUrl,
          'https://github.com/rozhikhin/desks/blob/main/'
          'docs/user/linux-deb/user-guide.md',
        );
      },
    );
  });
}
