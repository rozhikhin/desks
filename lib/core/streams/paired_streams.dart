import 'dart:async';

/// Events emitted by [watchPairedStreams].
sealed class PairedStreamUpdate<A, B> {
  const new();
}

/// Emitted once both streams have delivered their first data snapshot.
final class PairedInitial<A, B> extends PairedStreamUpdate<A, B> {
  /// [first] is the first stream's snapshot; [second] is the second's.
  const new({required this.first, required this.second});

  /// Latest value from the first stream at initialization.
  final A first;

  /// Latest value from the second stream at initialization.
  final B second;
}

/// Emitted after initialization whenever the first stream delivers a value.
final class PairedFirstUpdate<A, B> extends PairedStreamUpdate<A, B> {
  /// Wraps the updated [value] from the first stream.
  const new(this.value);

  /// New snapshot from the first stream.
  final A value;
}

/// Emitted after initialization (or early when allowed) on second stream data.
final class PairedSecondUpdate<A, B> extends PairedStreamUpdate<A, B> {
  /// Wraps the updated [value] from the second stream.
  const new(this.value);

  /// New snapshot from the second stream.
  final B value;
}

/// Synchronizes the initial emission of [first] and [second] without mutating
/// shared closure state in BLoC handlers, then emits updates individually.
///
/// Before either stream emits both initial values, arriving values are buffered
/// until the pair completes, emitting [PairedInitial]. When [emitSecondEarly]
/// returns `true` for a [second] event received before [first] has arrived,
/// initialization completes immediately with [PairedSecondUpdate], so early
/// guards do not block on slow primary queries.
Stream<PairedStreamUpdate<A, B>> watchPairedStreams<A, B>(
  Stream<A> first,
  Stream<B> second, {
  bool Function(B value)? emitSecondEarly,
}) {
  return _PairedRelay<A, B>(
    first: first,
    second: second,
    emitSecondEarly: emitSecondEarly,
  ).stream;
}

final class _PairedRelay<A, B> {
  new({required this._first, required this._second, this._emitSecondEarly}) {
    _controller = StreamController<PairedStreamUpdate<A, B>>(
      onListen: _listen,
      onPause: _pause,
      onResume: _resume,
      onCancel: _cancel,
    );
  }

  final Stream<A> _first;
  final Stream<B> _second;
  final bool Function(B value)? _emitSecondEarly;

  late final StreamController<PairedStreamUpdate<A, B>> _controller;
  StreamSubscription<A>? _firstSub;
  StreamSubscription<B>? _secondSub;

  var _initialized = false;
  var _hasFirst = false;
  var _hasSecond = false;
  late A _firstValue;
  late B _secondValue;
  var _firstDone = false;
  var _secondDone = false;

  Stream<PairedStreamUpdate<A, B>> get stream => _controller.stream;

  void _listen() {
    _firstSub = _first.listen(
      (value) {
        if (_initialized) {
          _controller.add(PairedFirstUpdate<A, B>(value));
          return;
        }
        _firstValue = value;
        _hasFirst = true;
        if (_hasSecond) {
          _initialized = true;
          _controller.add(
            PairedInitial<A, B>(first: _firstValue, second: _secondValue),
          );
        }
      },
      onError: _controller.addError,
      onDone: () {
        _firstDone = true;
        _closeIfBothDone();
      },
    );

    _secondSub = _second.listen(
      (value) {
        if (_initialized) {
          _controller.add(PairedSecondUpdate<A, B>(value));
          return;
        }
        _secondValue = value;
        _hasSecond = true;
        if (_hasFirst) {
          _initialized = true;
          _controller.add(
            PairedInitial<A, B>(first: _firstValue, second: _secondValue),
          );
        } else if (_emitSecondEarly?.call(value) ?? false) {
          _initialized = true;
          _controller.add(PairedSecondUpdate<A, B>(value));
        }
      },
      onError: _controller.addError,
      onDone: () {
        _secondDone = true;
        _closeIfBothDone();
      },
    );
  }

  void _closeIfBothDone() {
    if (_firstDone && _secondDone && !_controller.isClosed) {
      unawaited(_controller.close());
    }
  }

  void _pause() {
    _firstSub?.pause();
    _secondSub?.pause();
  }

  void _resume() {
    _firstSub?.resume();
    _secondSub?.resume();
  }

  Future<void> _cancel() async {
    await Future.wait<void>([
      if (_firstSub case final sub?) sub.cancel(),
      if (_secondSub case final sub?) sub.cancel(),
    ]);
  }
}
