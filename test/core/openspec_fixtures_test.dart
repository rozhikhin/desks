import 'dart:convert';
import 'dart:io';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/domain/position_calculator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  final validation = _readJsonMap('openspec/fixtures/validation_vectors.json');
  final ordering = _readJsonMap('openspec/fixtures/ordering_vectors.json');

  group('openspec/fixtures/validation_vectors.json', () {
    test('email vectors match EmailAddress rules', () {
      final email = _section(validation, 'email');
      expect(email['max_length'], 254);

      for (final item in _maps(email, 'valid')) {
        final input = item['input']! as String;
        final normalized = item['normalized']! as String;
        final vo = EmailAddress(input);
        expect(vo.isValid(), isTrue, reason: item['name'] as String?);
        expect(vo.getOrCrash(), normalized, reason: item['name'] as String?);
      }

      for (final item in _maps(email, 'invalid')) {
        final input = item['input']! as String;
        final vo = EmailAddress(input);
        expect(vo.isValid(), isFalse, reason: item['name'] as String?);
      }
    });

    test('password vectors match Password rules', () {
      final password = _section(validation, 'password');
      expect(password['min_length'], 8);
      expect(password['max_length'], 128);

      for (final item in _maps(password, 'valid')) {
        final input = item['input']! as String;
        final expected = item['value']! as String;
        final vo = Password(input);
        expect(vo.isValid(), isTrue, reason: item['name'] as String?);
        expect(vo.getOrCrash(), expected, reason: item['name'] as String?);
      }

      for (final item in _maps(password, 'invalid')) {
        final input = item['input']! as String;
        final vo = Password(input);
        expect(vo.isValid(), isFalse, reason: item['name'] as String?);
      }
    });

    test('title vectors match BoardTitle, ListTitle, and CardTitle', () {
      final title = _section(validation, 'title');
      expect(title['min_trimmed_length'], 1);
      expect(title['max_trimmed_length'], BoardTitle.maxLength);
      expect(ListTitle.maxLength, BoardTitle.maxLength);
      expect(CardTitle.maxLength, BoardTitle.maxLength);

      for (final item in _maps(title, 'valid')) {
        final input = item['input']! as String;
        final expected = item['normalized']! as String;
        final reason = item['name'] as String?;

        expect(BoardTitle(input).getOrCrash(), expected, reason: reason);
        expect(ListTitle(input).getOrCrash(), expected, reason: reason);
        expect(CardTitle(input).getOrCrash(), expected, reason: reason);
      }

      for (final item in _maps(title, 'invalid')) {
        final input = item['input']! as String;
        final error = item['error']! as String;
        final reason = item['name'] as String?;

        for (final result in <Either<ValueFailure, String>>[
          BoardTitle(input).value,
          ListTitle(input).value,
          CardTitle(input).value,
        ]) {
          expect(result.isLeft(), isTrue, reason: reason);
          result.match((failure) {
            if (error == 'emptyTitle') {
              expect(failure, isA<EmptyValue>(), reason: reason);
            } else if (error == 'titleTooLong') {
              expect(failure, isA<ExceedingLength>(), reason: reason);
            } else {
              fail('Unknown fixture error: $error');
            }
          }, (_) => fail('Expected failure for $reason'));
        }
      }
    });

    test('checklist_item_title vectors match ChecklistItemTitle rules', () {
      final itemTitle = _section(validation, 'checklist_item_title');
      expect(itemTitle['min_trimmed_length'], 1);
      expect(itemTitle['max_trimmed_length'], ChecklistItemTitle.maxLength);

      for (final item in _maps(itemTitle, 'valid')) {
        final input = item['input']! as String;
        final expected = item['normalized']! as String;
        final reason = item['name'] as String?;

        expect(
          ChecklistItemTitle(input).getOrCrash(),
          expected,
          reason: reason,
        );
      }

      for (final item in _maps(itemTitle, 'invalid')) {
        final input = item['input']! as String;
        final error = item['error']! as String;
        final reason = item['name'] as String?;
        final result = ChecklistItemTitle(input).value;

        expect(result.isLeft(), isTrue, reason: reason);
        result.match((failure) {
          if (error == 'emptyChecklistItemTitle') {
            expect(failure, isA<EmptyValue>(), reason: reason);
          } else if (error == 'checklistItemTitleTooLong') {
            expect(failure, isA<ExceedingLength>(), reason: reason);
          } else {
            fail('Unknown fixture error: $error');
          }
        }, (_) => fail('Expected failure for $reason'));
      }
    });

    test('card_description vectors match CardDescription rules', () {
      final desc = _section(validation, 'card_description');
      final maxLen = desc['invalid_max_length']! as int;
      expect(maxLen, CardDescription.maxLength);

      for (final item in _maps(desc, 'valid')) {
        final input = item['input']! as String;
        final expected = item['normalized']! as String;
        expect(
          CardDescription(input).getOrCrash(),
          expected,
          reason: item['name'] as String?,
        );
      }

      expect(CardDescription('x' * maxLen).isValid(), isTrue);
      expect(
        CardDescription('x' * (maxLen + 1)).value,
        isA<Left<ValueFailure, String>>(),
      );
    });

    test('board_color vectors match BoardColor palette', () {
      final color = _section(validation, 'board_color');
      expect(color['default'], BoardColor.defaultHex);
      final palette = _strings(color, 'valid_palette');
      expect(palette, BoardColor.palette);

      for (final hex in palette) {
        expect(BoardColor(hex).getOrCrash(), hex);
      }
      for (final item in _maps(color, 'invalid')) {
        final input = item['input']! as String;
        expect(
          BoardColor(input).isValid(),
          isFalse,
          reason: item['name'] as String?,
        );
      }
    });

    test('uuid vectors match UniqueId.fromUniqueString', () {
      final uuid = _section(validation, 'uuid');
      for (final validId in _strings(uuid, 'valid')) {
        expect(UniqueId.fromUniqueString(validId).isRight(), isTrue);
      }
      for (final invalidId in _strings(uuid, 'invalid')) {
        expect(UniqueId.fromUniqueString(invalidId).isLeft(), isTrue);
      }
    });
  });

  group('openspec/fixtures/ordering_vectors.json', () {
    const calculator = PositionCalculator();

    test('constants and placement cases match PositionCalculator', () {
      expect(ordering['step'], PositionCalculator.step);
      expect(ordering['min_gap'], PositionCalculator.minGap);

      for (final item in _maps(ordering, 'cases')) {
        final reason = item['name'] as String?;
        final neighbors = _doubles(item['neighbors'])
            .map(Position.new)
            .toList();
        final targetIndex = item['target_index']! as int;
        final expectedPosition = (item['expected_position']! as num).toDouble();
        final expectedRenumberedRaw = item['expected_renumbered'];

        final placement = calculator.calculate(
          neighborPositions: neighbors,
          targetIndex: targetIndex,
        );

        expect(
          placement.targetPosition.getOrCrash(),
          expectedPosition,
          reason: reason,
        );
        if (expectedRenumberedRaw == null) {
          expect(placement.renumberedNeighborPositions, isNull, reason: reason);
        } else {
          expect(
            placement.renumberedNeighborPositions
                ?.map((p) => p.getOrCrash())
                .toList(),
            _doubles(expectedRenumberedRaw),
            reason: reason,
          );
        }
      }

      for (final item in _maps(ordering, 'range_errors')) {
        final reason = item['name'] as String?;
        final neighbors = _doubles(item['neighbors'])
            .map(Position.new)
            .toList();
        final targetIndex = item['target_index']! as int;

        expect(
          () => calculator.calculate(
            neighborPositions: neighbors,
            targetIndex: targetIndex,
          ),
          throwsRangeError,
          reason: reason,
        );
      }
    });
  });
}

Map<String, Object?> _readJsonMap(String relativePath) {
  final raw = File(relativePath).readAsStringSync();
  return Map<String, Object?>.from(jsonDecode(raw) as Map<Object?, Object?>);
}

Map<String, Object?> _section(Map<String, Object?> root, String key) {
  return Map<String, Object?>.from(root[key]! as Map<Object?, Object?>);
}

List<Map<String, Object?>> _maps(Map<String, Object?> parent, String key) {
  final rawList = parent[key]! as List<Object?>;
  return [
    for (final item in rawList)
      Map<String, Object?>.from(item! as Map<Object?, Object?>),
  ];
}

List<String> _strings(Map<String, Object?> parent, String key) {
  final rawList = parent[key]! as List<Object?>;
  return [for (final item in rawList) item! as String];
}

List<double> _doubles(Object? rawList) {
  final list = rawList! as List<Object?>;
  return [for (final item in list) (item! as num).toDouble()];
}
