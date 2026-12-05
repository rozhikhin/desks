import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';

void main() {
  group('openspec/specs/kanban/ordering.md — '
      'Requirement: позиция (isFinite && > 0)', () {
    test('Requirement: позиция — положительные конечные значения', () {
      const samples = <double>[0.001, 1, 512, 1024, 1.5];

      for (final input in samples) {
        final position = Position(input);
        expect(position.isValid(), isTrue, reason: '$input');
        expect(position.getOrCrash(), input, reason: '$input');
        expect(
          position.value,
          Right<ValueFailure, double>(input),
          reason: '$input',
        );
      }

      final tiny = Position(double.minPositive);
      expect(double.minPositive.isFinite, isTrue);
      expect(double.minPositive, greaterThan(0));
      expect(tiny.isValid(), isTrue);
      expect(tiny.getOrCrash(), double.minPositive);

      expect(Position(1024), Position(1024));
      expect(Position(1024).hashCode, Position(1024).hashCode);
      expect(Position(1024), isNot(equals(Position(2048))));
    });

    test('Requirement: позиция — 0.0 и -0.0 отклоняются', () {
      final zero = Position(0);
      expect(zero.isValid(), isFalse);
      expect(
        zero.value,
        const Left<ValueFailure, double>(
          ValueFailure.invalidValue(failedValue: 0),
        ),
      );
      expect(zero.getOrCrash, throwsA(isA<UnexpectedValueError<double>>()));

      // IEEE -0.0. An int zero becomes +0.0 in a double parameter.
      const negativeZeroInput = -1.0 * 0;
      expect(negativeZeroInput.isNegative, isTrue);
      final negativeZero = Position(negativeZeroInput);
      expect(negativeZero.isValid(), isFalse);
      final stored = negativeZero.value.fold(
        (failure) => failure.maybeWhen(
          invalidValue: (failedValue) => failedValue,
          orElse: () => null,
        ),
        (_) => null,
      );
      expect(stored, isA<double>());
      final storedDouble = stored! as double;
      expect(storedDouble, 0);
      expect(storedDouble.isNegative, isTrue);
    });

    test('Requirement: позиция — отрицательные числа отклоняются', () {
      const samples = <double>[-1, -0.001, -1024];

      for (final input in samples) {
        final position = Position(input);
        expect(position.isValid(), isFalse, reason: '$input');
        expect(
          position.value,
          Left<ValueFailure, double>(
            ValueFailure.invalidValue(failedValue: input),
          ),
          reason: '$input',
        );
      }
    });

    test('Requirement: позиция — NaN, +infinity и -infinity отклоняются', () {
      final nan = Position(double.nan);
      expect(nan.isValid(), isFalse);
      final nanValue = nan.value.fold(
        (failure) => failure.maybeWhen(
          invalidValue: (failedValue) => failedValue,
          orElse: () => null,
        ),
        (_) => null,
      );
      expect(nanValue, isA<double>());
      expect((nanValue! as double).isNaN, isTrue);

      expect(Position(double.infinity).isValid(), isFalse);
      expect(
        Position(double.infinity).value,
        const Left<ValueFailure, double>(
          ValueFailure.invalidValue(failedValue: double.infinity),
        ),
      );
      expect(Position(double.negativeInfinity).isValid(), isFalse);
      expect(
        Position(double.negativeInfinity).value,
        const Left<ValueFailure, double>(
          ValueFailure.invalidValue(failedValue: double.negativeInfinity),
        ),
      );
    });

    test('Requirement: позиция — fromTrustedDouble соблюдает инвариант', () {
      expect(Position.fromTrustedDouble(1024).getOrCrash(), 1024);
      expect(Position.fromTrustedDouble(1024), Position(1024));
      expect(Position.fromTrustedDouble(0).isValid(), isFalse);
      expect(Position.fromTrustedDouble(-1).isValid(), isFalse);
      expect(Position.fromTrustedDouble(double.nan).isValid(), isFalse);
      expect(Position.fromTrustedDouble(double.infinity).isValid(), isFalse);
      expect(
        Position.fromTrustedDouble(double.negativeInfinity).isValid(),
        isFalse,
      );
      expect(
        Position.fromTrustedDouble(double.minPositive).getOrCrash(),
        double.minPositive,
      );
    });
  });
}
