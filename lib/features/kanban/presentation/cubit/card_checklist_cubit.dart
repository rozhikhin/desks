import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/kanban_validation.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/domain/position_calculator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Left, Right, Unit, unit;
import 'package:freezed_annotation/freezed_annotation.dart';

part 'card_checklist_cubit.freezed.dart';

/// Callback adding a new checklist item with raw [title].
typedef AddChecklistItemCallback =
    Future<Either<KanbanFailure, ChecklistItem>> Function(String title);

/// Callback toggling completion state of [itemId].
typedef ToggleChecklistItemCallback =
    Future<Either<KanbanFailure, Unit>> Function({
      required UniqueId itemId,
      required bool isCompleted,
    });

/// Callback updating the title of [itemId].
typedef UpdateChecklistItemTitleCallback =
    Future<Either<KanbanFailure, Unit>> Function({
      required UniqueId itemId,
      required String title,
    });

/// Callback deleting checklist item [itemId].
typedef DeleteChecklistItemCallback =
    Future<Either<KanbanFailure, Unit>> Function(UniqueId itemId);

/// Callback moving checklist item [itemId] to [targetIndex] among the other
/// items of the card.
typedef ReorderChecklistItemCallback =
    Future<Either<KanbanFailure, Unit>> Function({
      required UniqueId itemId,
      required int targetIndex,
    });

/// Ephemeral checklist state inside an open `EditCardDialog`.
@freezed
sealed class CardChecklistState with _$CardChecklistState {
  /// Holds the live checklist items, active mutation guard, and last error.
  const factory({
    required List<ChecklistItem> items,
    @Default(false) bool isMutating,
    KanbanFailure? failure,
  }) = _CardChecklistState;

  const new _();

  /// Derived completion progress across [items].
  ChecklistProgress get progress => ChecklistProgress.fromItems(items);
}

/// Manages checklist mutations inside `EditCardDialog` (SQLite auto-save) and
/// `CreateCardDialog` (local draft).
final class CardChecklistCubit extends Cubit<CardChecklistState> {
  /// Seeds the cubit with [initialItems] and persistence-backed callbacks.
  new({
    required List<ChecklistItem> initialItems,
    required this.onAdd,
    required this.onToggle,
    required this.onUpdateTitle,
    required this.onDelete,
    required this.onReorder,
  }) : super(
         CardChecklistState(
           items: List<ChecklistItem>.unmodifiable(initialItems),
         ),
       );

  /// In-memory draft cubit used in `CreateCardDialog` before the card exists
  /// in SQLite, applying the same domain validation rules.
  factory draft({List<ChecklistItem> initialItems = const <ChecklistItem>[]}) {
    final draftCardId = UniqueId();
    var nextPosition = PositionCalculator.step * (initialItems.length + 1);
    return CardChecklistCubit(
      initialItems: initialItems,
      onAdd: (title) async {
        final itemTitle = ChecklistItemTitle(title);
        final failure = failureForChecklistItemTitle(itemTitle.value);
        if (failure != null) {
          return Left(failure);
        }
        final item = ChecklistItem(
          id: UniqueId(),
          cardId: draftCardId,
          title: itemTitle,
          isCompleted: false,
          position: Position.fromTrustedDouble(nextPosition),
        );
        nextPosition += PositionCalculator.step;
        return Right(item);
      },
      onToggle: ({required itemId, required isCompleted}) async =>
          const Right(unit),
      onUpdateTitle: ({required itemId, required title}) async {
        final itemTitle = ChecklistItemTitle(title);
        final failure = failureForChecklistItemTitle(itemTitle.value);
        if (failure != null) {
          return Left(failure);
        }
        return const Right(unit);
      },
      onDelete: (_) async => const Right(unit),
      onReorder: ({required itemId, required targetIndex}) async =>
          const Right(unit),
    );
  }

  /// Persists a newly added checklist item.
  final AddChecklistItemCallback onAdd;

  /// Persists a completion toggle for an existing item.
  final ToggleChecklistItemCallback onToggle;

  /// Persists a title update for an existing item.
  final UpdateChecklistItemTitleCallback onUpdateTitle;

  /// Persists deletion of an existing item.
  final DeleteChecklistItemCallback onDelete;

  /// Persists reordering of an existing item.
  final ReorderChecklistItemCallback onReorder;

  /// Replaces items from an external board snapshot while idle.
  void syncItems(List<ChecklistItem> nextItems) {
    if (isClosed || state.isMutating) {
      return;
    }
    emit(state.copyWith(items: List<ChecklistItem>.unmodifiable(nextItems)));
  }

  /// Clears any visible checklist error banner.
  void clearFailure() {
    if (!isClosed && state.failure != null) {
      emit(state.copyWith(failure: null));
    }
  }

  /// Adds an item and updates local state immediately on success.
  Future<bool> addItem(String title) {
    return _runMutation<ChecklistItem>(() => onAdd(title), (created) {
      final exists = state.items.any((item) => item.id == created.id);
      return exists ? state.items : <ChecklistItem>[...state.items, created];
    });
  }

  /// Toggles [itemId] completion and updates local state immediately on
  /// success.
  Future<bool> toggleItem(UniqueId itemId, {required bool isCompleted}) {
    return _runMutation<Unit>(
      () => onToggle(itemId: itemId, isCompleted: isCompleted),
      (_) => [
        for (final item in state.items)
          if (item.id == itemId)
            item.copyWith(isCompleted: isCompleted)
          else
            item,
      ],
    );
  }

  /// Updates [itemId]'s title and refreshes local state on success.
  Future<bool> updateItemTitle(UniqueId itemId, String title) {
    return _runMutation<Unit>(
      () => onUpdateTitle(itemId: itemId, title: title),
      (_) {
        final validated = ChecklistItemTitle(title);
        if (!validated.isValid()) {
          return state.items;
        }
        return [
          for (final item in state.items)
            if (item.id == itemId) item.copyWith(title: validated) else item,
        ];
      },
    );
  }

  /// Deletes [itemId] and removes it from local state on success.
  Future<bool> deleteItem(UniqueId itemId) {
    return _runMutation<Unit>(
      () => onDelete(itemId),
      (_) => [
        for (final item in state.items)
          if (item.id != itemId) item,
      ],
    );
  }

  /// Moves [itemId] to [targetIndex] among the remaining items.
  ///
  /// Applies the reordered list optimistically while awaiting [onReorder] and
  /// rolls back to the previous list if [onReorder] fails or throws.
  Future<bool> reorderItem(UniqueId itemId, int targetIndex) async {
    if (isClosed || state.isMutating) {
      return false;
    }
    final previousItems = state.items;
    final sourceIndex = previousItems.indexWhere((item) => item.id == itemId);
    if (sourceIndex < 0 ||
        targetIndex < 0 ||
        targetIndex >= previousItems.length ||
        targetIndex == sourceIndex) {
      return false;
    }
    final optimistic = [...previousItems];
    final moved = optimistic.removeAt(sourceIndex);
    optimistic.insert(targetIndex, moved);

    emit(
      state.copyWith(
        items: List<ChecklistItem>.unmodifiable(optimistic),
        isMutating: true,
        failure: null,
      ),
    );
    var settled = false;
    final bool succeeded;
    try {
      final result = await onReorder(itemId: itemId, targetIndex: targetIndex);
      settled = true;
      succeeded = result.match(
        (failure) {
          if (!isClosed) {
            emit(
              state.copyWith(
                items: previousItems,
                isMutating: false,
                failure: failure,
              ),
            );
          }
          return false;
        },
        (_) {
          if (!isClosed) {
            emit(state.copyWith(isMutating: false));
          }
          return true;
        },
      );
    } finally {
      if (!settled && !isClosed) {
        emit(state.copyWith(items: previousItems, isMutating: false));
      }
    }
    return succeeded;
  }

  Future<bool> _runMutation<T>(
    Future<Either<KanbanFailure, T>> Function() action,
    List<ChecklistItem> Function(T value) apply,
  ) async {
    if (isClosed || state.isMutating) {
      return false;
    }
    emit(state.copyWith(isMutating: true, failure: null));
    var settled = false;
    final bool succeeded;
    try {
      final result = await action();
      settled = true;
      succeeded = result.match(
        (failure) {
          if (!isClosed) {
            emit(state.copyWith(isMutating: false, failure: failure));
          }
          return false;
        },
        (value) {
          if (!isClosed) {
            emit(
              state.copyWith(
                items: List<ChecklistItem>.unmodifiable(apply(value)),
                isMutating: false,
              ),
            );
          }
          return true;
        },
      );
    } finally {
      if (!settled && !isClosed) {
        emit(state.copyWith(isMutating: false));
      }
    }
    return succeeded;
  }
}
