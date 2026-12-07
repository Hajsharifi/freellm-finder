import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/keys/secure_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.freellm.finder/secure_window');

  test('the flag is asked for, and asked to be dropped again', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    const window = SecureWindow(channel);
    await window.setSecure(true);
    await window.setSecure(false);

    expect(calls, hasLength(2));
    expect(calls.first.method, 'setSecure');
    expect((calls.first.arguments as Map)['secure'], isTrue);
    expect((calls.last.arguments as Map)['secure'], isFalse);
  });

  test('a platform without the flag does not break the screen', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'unimplemented');
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    const window = SecureWindow(channel);

    // The window is a defence, not a requirement: a screen that cannot be
    // secured still shows the keys the user already stored.
    await window.setSecure(true);
    expect(window.setSecure(true), completes);
  });

  test('a missing plugin is the same answer', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      throw MissingPluginException();
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    const window = SecureWindow(channel);

    expect(window.setSecure(false), completes);
  });
}
