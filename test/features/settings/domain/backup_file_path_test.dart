import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/settings/domain/backup_file_path.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  group('openspec/specs/settings/spec.md — BackupFilePath', () {
    test('trims valid absolute path within 4096 characters', () {
      final pathVo = BackupFilePath(
        '  /home/alex/backups/desks-backup-20261212T200000Z.db  ',
      );
      expect(pathVo.isValid(), isTrue);
      expect(
        pathVo.getOrCrash(),
        '/home/alex/backups/desks-backup-20261212T200000Z.db',
      );
    });

    test('accepts path of exact maxLength 4096', () {
      final maxPath = '/${'a' * 4095}';
      expect(maxPath.length, BackupFilePath.maxLength);
      final pathVo = BackupFilePath(maxPath);
      expect(pathVo.isValid(), isTrue);
    });

    test('rejects empty or whitespace-only paths', () {
      expect(
        BackupFilePath('').value,
        const Left<ValueFailure, String>(ValueFailure.empty(failedValue: '')),
      );
      expect(
        BackupFilePath('   ').value,
        const Left<ValueFailure, String>(
          ValueFailure.empty(failedValue: '   '),
        ),
      );
    });

    test('rejects paths longer than 4096 characters', () {
      final overLimit = '/${'a' * 4096}';
      expect(
        BackupFilePath(overLimit).value,
        Left<ValueFailure, String>(
          ValueFailure.exceedingLength(
            failedValue: overLimit,
            maxLength: BackupFilePath.maxLength,
          ),
        ),
      );
    });

    test('rejects relative paths and paths containing NUL byte', () {
      expect(
        BackupFilePath('backup.db').value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidFormat(failedValue: 'backup.db'),
        ),
      );
      expect(
        BackupFilePath('/tmp/bad\u0000.db').value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidFormat(failedValue: '/tmp/bad\u0000.db'),
        ),
      );
    });
  });
}
