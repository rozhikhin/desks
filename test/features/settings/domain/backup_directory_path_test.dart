import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/settings/domain/backup_directory_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/settings/spec.md — Requirement: Валидация параметров '
      'резервного копирования (BackupDirectoryPath)', () {
    test('accepts trimmed absolute Linux path up to 4096 chars', () {
      final normal = BackupDirectoryPath('  /home/alex/backups/desks  ');
      expect(normal.isValid(), isTrue);
      expect(normal.getOrCrash(), '/home/alex/backups/desks');

      final root = BackupDirectoryPath('/');
      expect(root.isValid(), isTrue);
      expect(root.getOrCrash(), '/');

      final maxLen = '/${'a' * (BackupDirectoryPath.maxLength - 1)}';
      expect(BackupDirectoryPath(maxLen).isValid(), isTrue);
    });

    test('Scenario: Пустой или относительный путь каталога', () {
      expect(
        BackupDirectoryPath('').value.getLeft().toNullable(),
        isA<EmptyValue>(),
      );
      expect(
        BackupDirectoryPath('   \t\n  ').value.getLeft().toNullable(),
        isA<EmptyValue>(),
      );
      expect(
        BackupDirectoryPath('backups/desks').value.getLeft().toNullable(),
        isA<InvalidFormat>(),
      );
      expect(
        BackupDirectoryPath('~/backups').value.getLeft().toNullable(),
        isA<InvalidFormat>(),
      );
      expect(
        BackupDirectoryPath('/home/alex\u0000bad').value.getLeft().toNullable(),
        isA<InvalidFormat>(),
      );
    });

    test('rejects path exceeding 4096 chars', () {
      final tooLong = '/${'a' * BackupDirectoryPath.maxLength}';
      expect(
        BackupDirectoryPath(tooLong).value.getLeft().toNullable(),
        isA<ExceedingLength>(),
      );
    });
  });
}
