/* The single flight of one asynchronous start ( lot 490 ). The boot
   pre-warm of the editor and its first open ask the same pool at the
   same time: without a gate each caller starts its own pool, the last
   landing overwrites the shared client and the documents opened on
   the first pool render null ( the broken pages of a first open right
   after the start ). The gate lets every caller await the SAME start
   and memorizes the answer, a success as well as a failure, so no
   caller ever pays a second start. Pure Dart without any engine
   import: the test suite walks the races with a scriptable starter.
   SPDX-License-Identifier: MIT. */

/// The single flight of a starter that answers a nullable value.
class ClientStartFlight<T> {
  ClientStartFlight(this._starter);

  /// The start itself, called AT MOST once whatever the callers.
  final Future<T?> Function() _starter;

  Future<T?>? _flight;
  bool _done = false;
  T? _value;

  /// The value of the landed flight, null before it lands or on failure.
  T? get value => _value;

  /// The flight, in progress or landed, null when nobody asked yet.
  Future<T?>? get pending => _flight;

  /// True once the first flight landed ( success or failure ).
  bool get done => _done;

  /// Every caller awaits the same flight; the answer is memorized.
  Future<T?> call() {
    if (_done) return Future.value(_value);
    return _flight ??= _run();
  }

  Future<T?> _run() async {
    T? v;
    try {
      v = await _starter();
    } catch (_) {
      v = null;
    }
    _value = v;
    _done = true;
    return v;
  }
}
