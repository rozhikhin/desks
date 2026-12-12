import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'dialog_action_cubit.freezed.dart';

/// Ephemeral submission state for a single kanban modal dialog.
@freezed
sealed class DialogActionState with _$DialogActionState {
  /// Defaults to idle with no failure.
  const factory({@Default(false) bool isSubmitting, KanbanFailure? failure}) =
      _DialogActionState;
}

/// Runs one dialog action and tracks its in-flight and failure state locally.
final class DialogActionCubit extends Cubit<DialogActionState> {
  /// Starts idle with no active submission.
  new() : super(const DialogActionState());

  /// Executes [action], returning `true` when it completes with [Right].
  Future<bool> run(
    Future<Either<KanbanFailure, Object?>> Function() action,
  ) async {
    if (state.isSubmitting) {
      return false;
    }
    emit(const DialogActionState(isSubmitting: true));
    final result = await action();
    final succeeded = result.match(
      (failure) {
        if (!isClosed) {
          emit(DialogActionState(failure: failure));
        }
        return false;
      },
      (_) {
        if (!isClosed) {
          emit(const DialogActionState());
        }
        return true;
      },
    );
    return succeeded;
  }
}
