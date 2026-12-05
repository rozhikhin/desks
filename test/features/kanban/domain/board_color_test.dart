import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';

void main() {
  group('openspec/specs/kanban/boards.md — Requirement: Цвет', () {
    test('Requirement: Цвет — палитра из 8 цветов и defaultHex', () {
      expect(BoardColor.defaultHex, '#0079BF');
      expect(BoardColor.palette, const <String>[
        '#0079BF',
        '#D29034',
        '#519839',
        '#B04632',
        '#89609E',
        '#CD5A91',
        '#4BBF6B',
        '#00AECC',
      ]);
      expect(BoardColor.palette, hasLength(8));
      expect(BoardColor.palette.first, BoardColor.defaultHex);

      for (final hex in BoardColor.palette) {
        final color = BoardColor(hex);
        expect(color.isValid(), isTrue, reason: hex);
        expect(color.getOrCrash(), hex);
        expect(color.value, Right<ValueFailure, String>(hex));
        expect(color, BoardColor(hex));
      }

      expect(BoardColor(BoardColor.defaultHex).getOrCrash(), '#0079BF');
    });

    test('Scenario: Цвет вне палитры — #FFFFFF', () {
      const input = '#FFFFFF';
      final color = BoardColor(input);

      expect(color.isValid(), isFalse);
      expect(
        color.value,
        const Left<ValueFailure, String>(
          ValueFailure.invalidValue(failedValue: input),
        ),
      );
    });

    test(
      'Requirement: Цвет — нижний регистр и строки вне палитры отклоняются',
      () {
        const invalid = <String>[
          '#0079bf',
          '0079BF',
          '',
          ' #0079BF',
          '#0079BF ',
          '#0079Bf',
          'синий',
        ];

        for (final input in invalid) {
          final color = BoardColor(input);
          expect(color.isValid(), isFalse, reason: input);
          expect(
            color.value,
            Left<ValueFailure, String>(
              ValueFailure.invalidValue(failedValue: input),
            ),
            reason: input,
          );
        }
      },
    );

    test('Requirement: Цвет — fromTrustedString', () {
      final trusted = BoardColor.fromTrustedString(BoardColor.defaultHex);

      expect(trusted.getOrCrash(), '#0079BF');
      expect(trusted, BoardColor('#0079BF'));

      const stored = '#FFFFFF';
      expect(BoardColor.fromTrustedString(stored).getOrCrash(), stored);
    });
  });
}
