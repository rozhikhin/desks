import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/checklist_progress.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;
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

/// Manages instant-save checklist mutations inside `EditCardDialog`.
final class CardChecklistCubit extends Cubit<CardChecklistState> {
  /// Seeds the cubit with [initialItems] and repository-backed callbacks.
  new({
    required List<ChecklistItem> initialItems,
    required this.onAdd,
    required this.onToggle,
    required this.onUpdateTitle,
    required this.onDelete,
  }) : super(
         CardChecklistState(
           items: List<ChecklistItem>.unmodifiable(initialItems),
         ),
       );

  /// Persists a newly added checklist item.
  final AddChecklistItemCallback onAdd;

  /// Persists a completion toggle for an existing item.
  final ToggleChecklistItemCallback onToggle;

  /// Persists a title update for an existing item.
  final UpdateChecklistItemTitleCallback onUpdateTitle;

  /// Persists deletion of an existing item.
  final DeleteChecklistItemCallback onDelete;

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

  /// Toggles [itemId] completion and updates local state immediately on success.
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
