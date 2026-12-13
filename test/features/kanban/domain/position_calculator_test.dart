import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/domain/position_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = PositionCalculator();

  group('openspec/specs/kanban/ordering.md — Requirement: Новая позиция', () {
    test('Scenario: Пустой контейнер', () {
      final placement = calculator.calculate(
        neighborPositions: const <Position>[],
        targetIndex: 0,
      );

      expect(placement.targetPosition.getOrCrash(), 1024);
      expect(placement.renumberedNeighborPositions, isNull);
      expect(calculator.appendPosition(const <Position>[]), placement);
    });

    test('Scenario: Вставка в конец', () {
      final neighbors = [_position(1024), _position(2048)];
      final placement = calculator.calculate(
        neighborPositions: neighbors,
        targetIndex: neighbors.length,
      );

      expect(placement.targetPosition.getOrCrash(), 3072);
      expect(placement.renumberedNeighborPositions, isNull);
      expect(calculator.appendPosition(neighbors), placement);
    });

    test('Scenario: Вставка в начало', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(1024)],
        targetIndex: 0,
      );

      expect(placement.targetPosition.getOrCrash(), 512);
      expect(placement.renumberedNeighborPositions, isNull);
      expect(calculator.prependPosition([_position(1024)]), placement);
      expect(
        calculator.prependPosition(const <Position>[]),
        calculator.calculate(
          neighborPositions: const <Position>[],
          targetIndex: 0,
        ),
      );
    });

    test('Scenario: Вставка между соседями', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(1024), _position(2048)],
        targetIndex: 1,
      );

      expect(placement.targetPosition.getOrCrash(), 1536);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Requirement: Новая позиция — '
        'targetIndex вне 0..neighborPositions.length', () {
      final neighbors = [_position(1024), _position(2048)];

      expect(
        () =>
            calculator.calculate(neighborPositions: neighbors, targetIndex: -1),
        throwsRangeError,
      );
      expect(
        () => calculator.calculate(
          neighborPositions: neighbors,
          targetIndex: neighbors.length + 1,
        ),
        throwsRangeError,
      );
      expect(
        () => calculator.calculate(
          neighborPositions: const <Position>[],
          targetIndex: 1,
        ),
        throwsRangeError,
      );
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    test('Scenario: Первая колонка', () {
      final placement = calculator.appendPosition(const <Position>[]);

      expect(placement.targetPosition.getOrCrash(), 1024);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Scenario: Вторая колонка', () {
      final placement = calculator.appendPosition([_position(1024)]);

      expect(placement.targetPosition.getOrCrash(), 2048);
      expect(placement.renumberedNeighborPositions, isNull);
    });
  });

  group('openspec/specs/kanban/lists.md — Requirement: Перестановка', () {
    test('Scenario: Перенос в начало', () {
      // C is excluded; neighbors are A=1024 and B=2048.
      final placement = calculator.calculate(
        neighborPositions: [_position(1024), _position(2048)],
        targetIndex: 0,
      );

      expect(placement.targetPosition.getOrCrash(), 512);
      expect(placement.renumberedNeighborPositions, isNull);
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    test('Scenario: Первая карточка колонки', () {
      final placement = calculator.appendPosition(const <Position>[]);

      expect(placement.targetPosition.getOrCrash(), 1024);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Scenario: Вторая карточка', () {
      final placement = calculator.appendPosition([_position(1024)]);

      expect(placement.targetPosition.getOrCrash(), 2048);
      expect(placement.renumberedNeighborPositions, isNull);
    });
  });

  group('openspec/specs/kanban/cards.md — Requirement: Перетаскивание', () {
    test('Scenario: Ниже внутри той же колонки', () {
      // A is excluded; neighbors are B=2048 and C=3072.
      final placement = calculator.calculate(
        neighborPositions: [_position(2048), _position(3072)],
        targetIndex: 1,
      );

      expect(placement.targetPosition.getOrCrash(), 2560);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Scenario: В другую колонку', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(1024), _position(2048)],
        targetIndex: 1,
      );

      expect(placement.targetPosition.getOrCrash(), 1536);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Scenario: В начало другой колонки', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(1024)],
        targetIndex: 0,
      );

      expect(placement.targetPosition.getOrCrash(), 512);
      expect(placement.renumberedNeighborPositions, isNull);
    });

    test('Scenario: Перенос в пустую колонку', () {
      final placement = calculator.calculate(
        neighborPositions: const <Position>[],
        targetIndex: 0,
      );

      expect(placement.targetPosition.getOrCrash(), 1024);
      expect(placement.renumberedNeighborPositions, isNull);
    });
  });

  group('openspec/specs/kanban/ordering.md — Requirement: Перенумерация', () {
    test('Scenario: Зазор слишком мал — '
        'вставка в начало при first == 0.002', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(0.002)],
        targetIndex: 0,
      );

      expect(placement.renumberedNeighborPositions, isNull);
      expect(placement.targetPosition.getOrCrash(), 0.001);
      expect(placement.targetPosition.getOrCrash(), greaterThan(0));
    });

    test('Scenario: Зазор слишком мал — '
        'вставка в начало при first < 0.002', () {
      final neighbors = [_position(0.001999), _position(10)];
      final placement = calculator.calculate(
        neighborPositions: neighbors,
        targetIndex: 0,
      );

      expect(_values(placement.renumberedNeighborPositions), [1024, 2048]);
      expect(placement.targetPosition.getOrCrash(), 512);
      expect(calculator.prependPosition(neighbors), placement);
    });

    test('Scenario: Зазор слишком мал — '
        'разница соседей 0.002 без перенумерации', () {
      // 0.002 and 0.004 differ by exactly 0.002; each side of the
      // midpoint is exactly 0.001. 1024 + 0.002 is not that exact.
      final placement = calculator.calculate(
        neighborPositions: [_position(0.002), _position(0.004)],
        targetIndex: 1,
      );
      final value = placement.targetPosition.getOrCrash();

      expect(placement.renumberedNeighborPositions, isNull);
      expect(value, 0.003);
      expect(value - 0.002, 0.001);
      expect(0.004 - value, 0.001);
    });

    test('Scenario: Зазор слишком мал — разница соседей меньше 0.002', () {
      final neighbors = [
        _position(1024),
        _position(1024.001999),
        _position(5000),
      ];
      final placement = calculator.calculate(
        neighborPositions: neighbors,
        targetIndex: 1,
      );

      expect(_values(placement.renumberedNeighborPositions), [
        1024,
        2048,
        3072,
      ]);
      expect(placement.targetPosition.getOrCrash(), 1536);
    });

    test('Scenario: Зазор слишком мал — одинаковые позиции соседей', () {
      final placement = calculator.calculate(
        neighborPositions: [_position(1024), _position(1024)],
        targetIndex: 1,
      );

      expect(_values(placement.renumberedNeighborPositions), [1024, 2048]);
      expect(placement.targetPosition.getOrCrash(), 1536);
    });

    test('Scenario: Зазор слишком мал — '
        'вставка в конец при потере точности', () {
      final placement = calculator.appendPosition([
        _position(double.maxFinite),
      ]);

      expect(_values(placement.renumberedNeighborPositions), [1024]);
      expect(placement.targetPosition.getOrCrash(), 2048);
      expect(placement.targetPosition.getOrCrash().isFinite, isTrue);
    });

    test('Scenario: Зазор слишком мал — многократные вставки в начало', () {
      var positions = <Position>[];
      var sawRenumber = false;

      for (var step = 0; step < 30; step++) {
        final placement = calculator.calculate(
          neighborPositions: positions,
          targetIndex: 0,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          sawRenumber = true;
          expect(_values(renumbered), _grid(positions.length));
        }
        positions = _apply(
          neighbors: positions,
          targetIndex: 0,
          placement: placement,
        );
        _expectStrict(positions);
      }

      expect(sawRenumber, isTrue);
    });

    test('Scenario: Зазор слишком мал — '
        'многократные вставки в один промежуток', () {
      var positions = <Position>[_position(1024), _position(2048)];
      var sawRenumber = false;

      for (var step = 0; step < 30; step++) {
        final placement = calculator.calculate(
          neighborPositions: positions,
          targetIndex: 1,
        );
        final renumbered = placement.renumberedNeighborPositions;
        if (renumbered != null) {
          sawRenumber = true;
          expect(_values(renumbered), _grid(positions.length));
        }
        positions = _apply(
          neighbors: positions,
          targetIndex: 1,
          placement: placement,
        );
        _expectStrict(positions);
      }

      expect(sawRenumber, isTrue);
    });
  });
}

Position _position(double value) => Position(value);

List<double> _values(List<Position>? positions) {
  expect(positions, isNotNull);
  return positions!.map((position) => position.getOrCrash()).toList();
}

List<double> _grid(int count) =>
    List<double>.generate(count, (index) => 1024.0 * (index + 1));

List<Position> _apply({
  required List<Position> neighbors,
  required int targetIndex,
  required PositionPlacement placement,
}) {
  final renumbered = placement.renumberedNeighborPositions;
  return <Position>[if (renumbered == null) ...neighbors else ...renumbered]
    ..insert(targetIndex, placement.targetPosition);
}

void _expectStrict(List<Position> positions) {
  expect(positions, isNotEmpty);
  var previous = 0.0;
  for (final position in positions) {
    final value = position.getOrCrash();
    expect(value.isFinite, isTrue);
    expect(value, greaterThan(previous));
    previous = value;
  }
}
