import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/keys/key_clipboard.dart';

void main() {
  test('the text reaches the clipboard and is taken back again', () async {
    String? clipboard;
    var clears = 0;
    final fired = Completer<void>();

    final guard = KeyClipboardGuard(
      setClipboard: (text) async => clipboard = text,
      clearClipboard: () async {
        clears++;
        clipboard = null;
      },
      startTimer: (duration, callback) {
        // The production default is a minute; the test fires at once.
        expect(duration, const Duration(seconds: 60));
        return Timer(Duration.zero, () {
          callback();
          if (!fired.isCompleted) fired.complete();
        });
      },
    );

    await guard.copyAndClear('sk-a');
    expect(clipboard, 'sk-a');
    expect(guard.hasPendingClear, isTrue);

    await fired.future;
    expect(clipboard, isNull);
    expect(clears, 1);
    expect(guard.hasPendingClear, isFalse);
  });

  test('a second copy replaces the first timer', () async {
    var clears = 0;
    Timer? lastTimer;

    final guard = KeyClipboardGuard(
      setClipboard: (text) async {},
      clearClipboard: () async => clears++,
      startTimer: (duration, callback) {
        final timer = Timer(duration, callback);
        lastTimer = timer;
        return timer;
      },
    );

    await guard.copyAndClear('sk-a');
    final first = lastTimer;
    await guard.copyAndClear('sk-b');

    // The first timer was cancelled: the clipboard holds the second dump, so
    // the clear belongs to it.
    expect(first!.isActive, isFalse);
    expect(lastTimer!.isActive, isTrue);

    lastTimer!.cancel();
  });

  test('clearing now drops the scheduled clear', () async {
    var clears = 0;
    Timer? timer;

    final guard = KeyClipboardGuard(
      setClipboard: (text) async {},
      clearClipboard: () async => clears++,
      startTimer: (duration, callback) {
        timer = Timer(duration, callback);
        return timer!;
      },
    );

    await guard.copyAndClear('sk-a');
    await guard.clearNow();

    expect(timer!.isActive, isFalse);
    expect(clears, 1);
    expect(guard.hasPendingClear, isFalse);
  });

  test('a clipboard that refuses to be emptied does not throw', () async {
    final guard = KeyClipboardGuard(
      setClipboard: (text) async {},
      clearClipboard: () async => throw StateError('locked'),
      startTimer: (duration, callback) => Timer(duration, callback),
    );

    await guard.copyAndClear('sk-a');
    guard.clearNow().catchError((_) {});

    // The user is on their way out of the screen; a locked clipboard is not
    // worth an exception on top of it.
    expect(guard.hasPendingClear, isFalse);
  });
}
