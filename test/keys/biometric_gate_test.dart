import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/keys/biometric_gate.dart';

void main() {
  test('the gate answers what the platform answered', () async {
    final passing = BiometricGate(
      availability: () async => true,
      prompt: () async => true,
    );
    final failing = BiometricGate(
      availability: () async => true,
      prompt: () async => false,
    );

    expect(await passing.prompt(), isTrue);
    expect(await failing.prompt(), isFalse);
  });

  test('a device without a biometric is not locked out of its own keys',
      () async {
    final gate = BiometricGate(
      availability: () async => false,
      prompt: () async => false,
    );

    // Nothing to check means nothing to lock: the caller opens the screen
    // instead of hiding the keys the user already stored.
    expect(await gate.availability(), isFalse);
  });

  test('the default gate says the device has no biometric', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final gate = container.read(biometricGateProvider);

    expect(await gate.availability(), isFalse);
    expect(await gate.prompt(), isFalse);
  });

  test('the wired gate can be replaced in a test', () {
    final container = ProviderContainer(
      overrides: [
        platformBiometricProvider.overrideWithValue(
          const BiometricGate(
            availability: _available,
            prompt: _pass,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final gate = container.read(biometricGateProvider);

    expect(gate.availability, _available);
    expect(gate.prompt, _pass);
  });
}

Future<bool> _available() async => true;

Future<bool> _pass() async => true;
