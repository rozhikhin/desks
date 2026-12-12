import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/presentation/cubit/dialog_action_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  group('DialogActionCubit', () {
    blocTest<DialogActionCubit, DialogActionState>(
      'emits submitting then idle and returns true on Right',
      build: DialogActionCubit.new,
      act: (cubit) async {
        final ok = await cubit.run(() async => const Right(unit));
        expect(ok, isTrue);
      },
      expect: () => const [
        DialogActionState(isSubmitting: true),
        DialogActionState(),
      ],
    );

    blocTest<DialogActionCubit, DialogActionState>(
      'emits submitting then failure and returns false on Left',
      build: DialogActionCubit.new,
      act: (cubit) async {
        final ok = await cubit.run(
          () async => const Left(KanbanFailure.emptyTitle()),
        );
        expect(ok, isFalse);
      },
      expect: () => const [
        DialogActionState(isSubmitting: true),
        DialogActionState(failure: KanbanFailure.emptyTitle()),
      ],
    );

    test('ignores concurrent run while submission is in flight', () async {
      final cubit = DialogActionCubit();
      addTearDown(cubit.close);
      final gate = Completer<Either<KanbanFailure, Unit>>();
      var calls = 0;

      final first = cubit.run(() {
        calls++;
        return gate.future;
      });
      final second = await cubit.run(() async {
        calls++;
        return const Right(unit);
      });

      expect(second, isFalse);
      expect(calls, 1);
      expect(cubit.state, const DialogActionState(isSubmitting: true));

      gate.complete(const Right(unit));
      expect(await first, isTrue);
      expect(cubit.state, const DialogActionState());
    });

    test('does not throw if closed before async action completes', () async {
      final cubit = DialogActionCubit();
      final gate = Completer<Either<KanbanFailure, Unit>>();
      final pending = cubit.run(() => gate.future);

      await cubit.close();
      gate.complete(const Right(unit));

      expect(await pending, isTrue);
    });
  });
}
