import 'dart:async';

import 'package:desks/core/streams/paired_streams.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('watchPairedStreams', () {
    test(
      'waits for both streams before PairedInitial when first arrives first',
      () async {
        final first = StreamController<int>();
        final second = StreamController<String>();
        final updates = <PairedStreamUpdate<int, String>>[];
        final sub = watchPairedStreams(
          first.stream,
          second.stream,
        ).listen(updates.add);
        addTearDown(() async {
          await sub.cancel();
          await first.close();
          await second.close();
        });

        first.add(1);
        await Future<void>.delayed(Duration.zero);
        expect(updates, isEmpty);

        second.add('a');
        await Future<void>.delayed(Duration.zero);
        expect(updates, hasLength(1));
        final initial = updates.single as PairedInitial<int, String>;
        expect(initial.first, 1);
        expect(initial.second, 'a');

        first.add(2);
        second.add('b');
        await Future<void>.delayed(Duration.zero);
        expect(updates, hasLength(3));
        expect((updates[1] as PairedFirstUpdate<int, String>).value, 2);
        expect((updates[2] as PairedSecondUpdate<int, String>).value, 'b');
      },
    );

    test('waits for both streams when second arrives before first', () async {
      final first = StreamController<int>();
      final second = StreamController<String>();
      final updates = <PairedStreamUpdate<int, String>>[];
      final sub = watchPairedStreams(
        first.stream,
        second.stream,
      ).listen(updates.add);
      addTearDown(() async {
        await sub.cancel();
        await first.close();
        await second.close();
      });

      second.add('a');
      await Future<void>.delayed(Duration.zero);
      expect(updates, isEmpty);

      first.add(1);
      await Future<void>.delayed(Duration.zero);
      expect(updates, hasLength(1));
      final initial = updates.single as PairedInitial<int, String>;
      expect(initial.first, 1);
      expect(initial.second, 'a');
    });

    test('emitSecondEarly emits PairedSecondUpdate before first arrives and '
        'subsequent first arrival emits PairedFirstUpdate', () async {
      final first = StreamController<int>();
      final second = StreamController<bool>();
      final updates = <PairedStreamUpdate<int, bool>>[];
      final sub = watchPairedStreams(
        first.stream,
        second.stream,
        emitSecondEarly: (disabled) => disabled,
      ).listen(updates.add);
      addTearDown(() async {
        await sub.cancel();
        await first.close();
        await second.close();
      });

      second.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(updates, hasLength(1));
      expect((updates[0] as PairedSecondUpdate<int, bool>).value, isTrue);

      first.add(42);
      await Future<void>.delayed(Duration.zero);
      expect(updates, hasLength(2));
      expect((updates[1] as PairedFirstUpdate<int, bool>).value, 42);
    });

    test(
      'emitSecondEarly emits PairedInitial when first has already arrived',
      () async {
        final first = StreamController<int>();
        final second = StreamController<bool>();
        final updates = <PairedStreamUpdate<int, bool>>[];
        final sub = watchPairedStreams(
          first.stream,
          second.stream,
          emitSecondEarly: (disabled) => disabled,
        ).listen(updates.add);
        addTearDown(() async {
          await sub.cancel();
          await first.close();
          await second.close();
        });

        first.add(7);
        await Future<void>.delayed(Duration.zero);
        expect(updates, isEmpty);

        second.add(true);
        await Future<void>.delayed(Duration.zero);
        expect(updates, hasLength(1));
        final initial = updates.single as PairedInitial<int, bool>;
        expect(initial.first, 7);
        expect(initial.second, isTrue);
      },
    );

    test('forwards errors, cancels both sources, and closes only when both '
        'sources finish', () async {
      var firstCanceled = false;
      var secondCanceled = false;
      final first = StreamController<int>(
        onCancel: () {
          firstCanceled = true;
        },
      );
      final second = StreamController<String>(
        onCancel: () {
          secondCanceled = true;
        },
      );

      final errors = <Object>[];
      var closed = false;
      final sub = watchPairedStreams(first.stream, second.stream).listen(
        (_) {},
        onError: errors.add,
        onDone: () {
          closed = true;
        },
      );

      first.addError(StateError('boom'));
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));

      await first.close();
      await Future<void>.delayed(Duration.zero);
      expect(closed, isFalse);

      await sub.cancel();
      expect(firstCanceled, isTrue);
      expect(secondCanceled, isTrue);
      await second.close();
    });
  });
}
