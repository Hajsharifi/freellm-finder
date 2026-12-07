import 'dart:async';

/// Writes a key dump to the clipboard and takes it back.
///
/// A key dump pasted into a clipboard is the one place a key leaves the app
/// without the user meaning to keep it there: every app that later reads the
/// clipboard sees it. The guard copies the text and clears it again after
/// [clearAfter], so the window where the key is readable is the one the user
/// needs to paste it, and nothing more.
class KeyClipboardGuard {
  KeyClipboardGuard({
    required Future<void> Function(String text) setClipboard,
    required Future<void> Function() clearClipboard,
    Duration clearAfter = const Duration(seconds: 60),
    TimerFactory startTimer = _defaultTimer,
  })  : _setClipboard = setClipboard,
        _clearClipboard = clearClipboard,
        _clearAfter = clearAfter,
        _startTimer = startTimer;

  final Future<void> Function(String text) _setClipboard;
  final Future<void> Function() _clearClipboard;
  final Duration _clearAfter;
  final TimerFactory _startTimer;

  Timer? _pendingClear;

  /// Whether a clear is still scheduled.
  bool get hasPendingClear => _pendingClear?.isActive ?? false;

  /// Copies [text] and schedules the clear.
  ///
  /// A second call replaces the first: the timer belongs to what is in the
  /// clipboard now, not to what was there before.
  Future<void> copyAndClear(String text) async {
    await _setClipboard(text);
    _pendingClear?.cancel();
    _pendingClear = _startTimer(_clearAfter, _clear);
  }

  /// Clears the clipboard now and forgets the timer.
  Future<void> clearNow() async {
    _pendingClear?.cancel();
    _pendingClear = null;
    await _clearClipboard();
  }

  void _clear() {
    _pendingClear = null;
    // The clear is best-effort: a clipboard that refuses to be emptied must
    // not throw while the user is on their way out of the screen.
    _clearClipboard().ignore();
  }
}

/// Starts a one-shot timer; injectable so the tests do not wait a minute.
typedef TimerFactory = Timer Function(Duration duration, void Function());

/// The real timer, named so the default can be a named function.
Timer _defaultTimer(Duration duration, void Function() callback) =>
    Timer(duration, callback);
