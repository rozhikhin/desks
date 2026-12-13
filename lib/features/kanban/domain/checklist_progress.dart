import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// Derived completion progress for a card's checklist.
@immutable
final class ChecklistProgress {
  /// [completedCount] must be in `0..totalCount`.
  const new({required this.completedCount, required this.totalCount})
    : assert(completedCount >= 0, 'completedCount must be non-negative'),
      assert(totalCount >= 0, 'totalCount must be non-negative'),
      assert(
        completedCount <= totalCount,
        'completedCount cannot exceed totalCount',
      );

  /// Derives progress from [items].
  factory fromItems(Iterable<ChecklistItem> items) {
    var total = 0;
    var completed = 0;
    for (final item in items) {
      total++;
      if (item.isCompleted) {
        completed++;
      }
    }
    return ChecklistProgress(completedCount: completed, totalCount: total);
  }

  /// Progress for a card with zero checklist items.
  static const empty = ChecklistProgress(completedCount: 0, totalCount: 0);

  /// Number of checked items (`isCompleted == true`).
  final int completedCount;

  /// Total number of items in the checklist.
  final int totalCount;

  /// Whether the checklist has no items.
  bool get isEmpty => totalCount == 0;

  /// Whether the checklist has at least one item.
  bool get isNotEmpty => totalCount > 0;

  /// Whether every item in a non-empty checklist is completed.
  bool get isCompleted => totalCount > 0 && completedCount == totalCount;

  /// Completion fraction in `0.0..1.0` (`0.0` when empty).
  double get ratio => totalCount == 0 ? 0 : completedCount / totalCount;

  /// Compact counter label (`completed/total`, e.g. `2/5`).
  String get label => '$completedCount/$totalCount';

  @override
  bool operator ==(Object other) {
    return other is ChecklistProgress &&
        other.runtimeType == runtimeType &&
        other.completedCount == completedCount &&
        other.totalCount == totalCount;
  }

  @override
  int get hashCode => Object.hash(runtimeType, completedCount, totalCount);

  @override
  String toString() {
    return 'ChecklistProgress(completedCount: $completedCount, '
        'totalCount: $totalCount)';
  }
}
