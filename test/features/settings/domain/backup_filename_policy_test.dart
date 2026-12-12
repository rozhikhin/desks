import 'package:desks/features/settings/domain/backup_filename_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(
    'openspec/specs/settings/spec.md — Requirement: Очистка устаревших копий '
    '(BackupFilenamePolicy)',
    () {
      const releasePolicy = BackupFilenamePolicy();
      const devPolicy = BackupFilenamePolicy(
        prefix: BackupFilenamePolicy.devPrefix,
      );

      test('formats UTC filenames with optional collision suffix', () {
        final instant = DateTime.utc(2026, 12, 12, 9, 5, 3);
        expect(
          releasePolicy.formatFilename(instant),
          'desks-backup-20261212T090503Z.db',
        );
        expect(
          releasePolicy.formatFilename(instant, collisionIndex: 2),
          'desks-backup-20261212T090503Z-2.db',
        );
        expect(
          devPolicy.formatFilename(instant),
          'desks-dev-backup-20261212T090503Z.db',
        );
      });

      test('parses valid matching timestamps and ignores unrelated files', () {
        expect(
          releasePolicy.tryParseTimestampUtc(
            'desks-backup-20261212T090503Z.db',
          ),
          DateTime.utc(2026, 12, 12, 9, 5, 3),
        );
        expect(
          releasePolicy.tryParseTimestampUtc(
            'desks-backup-20261212T090503Z-3.db',
          ),
          DateTime.utc(2026, 12, 12, 9, 5, 3),
        );
        // Reject invalid calendar dates, wrong prefix, .tmp, unrelated names.
        expect(
          releasePolicy.tryParseTimestampUtc(
            'desks-backup-20260230T090503Z.db',
          ),
          isNull,
        );
        expect(
          releasePolicy.tryParseTimestampUtc(
            'desks-dev-backup-20261212T090503Z.db',
          ),
          isNull,
        );
        expect(
          releasePolicy.tryParseTimestampUtc(
            'desks-backup-20261212T090503Z.db.tmp',
          ),
          isNull,
        );
        expect(releasePolicy.tryParseTimestampUtc('notes.txt'), isNull);
        expect(releasePolicy.tryParseTimestampUtc('app.db'), isNull);
      });

      test(
        'Scenario: Удаление копий старше срока хранения — exact cutoff, '
        'ignores unrelated and other-prefix files, excludes newly created',
        () {
          final nowUtc = DateTime.utc(2026, 12, 31, 12);
          final exactCutoff = nowUtc.subtract(const Duration(days: 30));
          final oneSecondOlder = exactCutoff.subtract(
            const Duration(seconds: 1),
          );
          final oneSecondNewer = exactCutoff.add(const Duration(seconds: 1));
          final thirtyOneDaysOld = nowUtc.subtract(const Duration(days: 31));

          final files = <String>[
            releasePolicy.formatFilename(thirtyOneDaysOld),
            releasePolicy.formatFilename(oneSecondOlder),
            releasePolicy.formatFilename(exactCutoff),
            releasePolicy.formatFilename(oneSecondNewer),
            releasePolicy.formatFilename(nowUtc),
            devPolicy.formatFilename(thirtyOneDaysOld),
            'notes.txt',
            'manual-copy.db',
          ];

          final expired = releasePolicy.findExpiredFilenames(
            filenames: files,
            nowUtc: nowUtc,
            retentionDays: 30,
            excludeFilename: releasePolicy.formatFilename(nowUtc),
          );

          expect(expired, <String>[
            releasePolicy.formatFilename(thirtyOneDaysOld),
            releasePolicy.formatFilename(oneSecondOlder),
          ]);
        },
      );
    },
  );
}
