import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/settings/domain/retention_days.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/settings/spec.md — Requirement: Валидация параметров '
      'резервного копирования (RetentionDays)', () {
    test('default is 30 and accepts inclusive range 1..3650', () {
      expect(RetentionDays.defaultDays, 30);
      expect(RetentionDays(1).getOrCrash(), 1);
      expect(RetentionDays(30).getOrCrash(), 30);
      expect(RetentionDays(3650).getOrCrash(), 3650);

      expect(RetentionDays.fromInput(' 1 ').getOrCrash(), 1);
      expect(RetentionDays.fromInput('30').getOrCrash(), 30);
      expect(RetentionDays.fromInput('3650').getOrCrash(), 3650);
    });

    test('Scenario: Некорректный срок хранения', () {
      for (final badInt in <int>[-5, 0, 3651]) {
        expect(
          RetentionDays(badInt).value.getLeft().toNullable(),
          isA<InvalidValue>(),
        );
      }
      for (final badInput in <String>[
        '',
        '   ',
        '0',
        '-5',
        '+30',
        '3651',
        '30.5',
        'abc',
        '999999999999999999999',
      ]) {
        expect(
          RetentionDays.fromInput(badInput).value.getLeft().toNullable(),
          isA<InvalidValue>(),
          reason: 'Expected invalid for "$badInput"',
        );
      }
    });
  });
}
