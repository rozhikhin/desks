import 'package:desks/features/kanban/domain/position.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'position_calculator.freezed.dart';

/// Where to place an item, and the neighbor grid when a gap is too small.
///
/// [renumberedNeighborPositions] is null when the current gaps are enough.
/// Otherwise it has one [Position] per neighbor, in the same order:
/// `1024`, `2048`, `3072`, and so on. The moved item is not in that list.
@freezed
sealed class PositionPlacement with _$PositionPlacement {
  const factory({
    required Position targetPosition,
    List<Position>? renumberedNeighborPositions,
  }) = _PositionPlacement;
}

/// Pure ordering math from `openspec/specs/kanban/ordering.md`.
///
/// Callers pass neighbors already sorted by position ASC, id ASC, without
/// the dragged item. Persistence applies the result in one transaction.
final class PositionCalculator {
  const new();

  /// Distance between fresh grid slots.
  static const step = 1024.0;

  /// Minimum distance from the new position to either neighbor.
  static const minGap = 0.001;

  /// Position for inserting at [targetIndex] in `0..neighborPositions.length`.
  ///
  /// Throws [RangeError] when [targetIndex] is outside that range.
  /// A gap below [minGap], a non-finite candidate, or a candidate that is
  /// not strictly positive renumbers every neighbor and recalculates.
  PositionPlacement calculate({
    required List<Position> neighborPositions,
    required int targetIndex,
  }) {
    final length = neighborPositions.length;
    if (targetIndex < 0 || targetIndex > length) {
      throw RangeError.range(targetIndex, 0, length, 'targetIndex');
    }
    if (length == 0) {
      return _placed(_requirePosition(step));
    }
    if (targetIndex == length) {
      return _append(neighborPositions);
    }
    if (targetIndex == 0) {
      return _prepend(neighborPositions);
    }
    return _insertBetween(neighborPositions, targetIndex);
  }

  /// Appends after [existingPositions], including the empty-container case.
  PositionPlacement appendPosition(List<Position> existingPositions) =>
      calculate(
        neighborPositions: existingPositions,
        targetIndex: existingPositions.length,
      );

  /// Prepends before [existingPositions], including the empty-container case.
  PositionPlacement prependPosition(List<Position> existingPositions) =>
      calculate(neighborPositions: existingPositions, targetIndex: 0);

  PositionPlacement _append(List<Position> neighborPositions) {
    final last = neighborPositions.last.getOrCrash();
    final candidate = last + step;
    if (!candidate.isFinite || candidate - last < minGap) {
      return _renumbered(
        neighborCount: neighborPositions.length,
        targetIndex: neighborPositions.length,
      );
    }
    return _placed(_requirePosition(candidate));
  }

  PositionPlacement _prepend(List<Position> neighborPositions) {
    final first = neighborPositions.first.getOrCrash();
    final candidate = first / 2.0;
    final gap = first - candidate;
    if (!candidate.isFinite || gap < minGap || candidate <= 0) {
      return _renumbered(
        neighborCount: neighborPositions.length,
        targetIndex: 0,
      );
    }
    return _placed(_requirePosition(candidate));
  }

  PositionPlacement _insertBetween(
    List<Position> neighborPositions,
    int targetIndex,
  ) {
    final left = neighborPositions[targetIndex - 1].getOrCrash();
    final right = neighborPositions[targetIndex].getOrCrash();
    final candidate = left + (right - left) / 2.0;
    if (!candidate.isFinite ||
        candidate - left < minGap ||
        right - candidate < minGap) {
      return _renumbered(
        neighborCount: neighborPositions.length,
        targetIndex: targetIndex,
      );
    }
    return _placed(_requirePosition(candidate));
  }

  PositionPlacement _renumbered({
    required int neighborCount,
    required int targetIndex,
  }) {
    final renumbered = List<Position>.unmodifiable([
      for (var index = 0; index < neighborCount; index++)
        _requirePosition(step * (index + 1)),
    ]);

    return PositionPlacement(
      targetPosition: _requirePosition(
        _recalculatedTarget(renumbered: renumbered, targetIndex: targetIndex),
      ),
      renumberedNeighborPositions: renumbered,
    );
  }

  double _recalculatedTarget({
    required List<Position> renumbered,
    required int targetIndex,
  }) {
    if (targetIndex == 0) {
      return renumbered.first.getOrCrash() / 2.0;
    }
    if (targetIndex == renumbered.length) {
      return renumbered.last.getOrCrash() + step;
    }
    final newLeft = renumbered[targetIndex - 1].getOrCrash();
    final newRight = renumbered[targetIndex].getOrCrash();
    return (newLeft + newRight) / 2.0;
  }

  PositionPlacement _placed(Position targetPosition) =>
      PositionPlacement(targetPosition: targetPosition);

  Position _requirePosition(double raw) {
    final position = Position(raw);
    assert(position.isValid(), 'Position must be finite and > 0, got $raw');
    return position;
  }
}
