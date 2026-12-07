import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the device has a biometric the user has enrolled.
typedef BiometricAvailability = Future<bool> Function();

/// Asks the user to pass the device's biometric check.
///
/// The app never holds a biometric itself: the platform compares the finger,
/// and all the app learns is "yes" or "no". A failure answer is a failure, so
/// the caller cannot tell a cancelled check from a wrong finger — by design,
/// neither can an attacker.
typedef BiometricPrompt = Future<bool> Function();

/// The biometric seam the keys screen depends on.
///
/// The production implementation is backed by `local_auth`; the tests use a
/// prompt that answers whatever the test says. The seam keeps the platform
/// plugin out of the widget test, which is the only way a lock screen can be
/// tested without a fingerprint.
class BiometricGate {
  const BiometricGate({
    required this.availability,
    required this.prompt,
  });

  /// Whether a biometric is available on this device.
  final BiometricAvailability availability;

  /// Runs the check; `true` when the user passed.
  final BiometricPrompt prompt;
}

/// The gate the app uses.
///
/// It reads the wired platform gate, which the widget tests override. The
/// default answers "not available", so an app built without a biometric plugin
/// still opens the keys screen rather than locking the user out of the keys
/// they already stored.
final biometricGateProvider = Provider<BiometricGate>((ref) {
  return ref.watch(platformBiometricProvider);
});

/// The wired platform biometric.
///
/// The app composition root replaces this with the `local_auth`-backed gate;
/// until it does, the gate answers "not available" and the screen opens.
final platformBiometricProvider = Provider<BiometricGate>((ref) {
  return const BiometricGate(
    availability: _unavailable,
    prompt: _unavailablePrompt,
  );
});

Future<bool> _unavailable() async => false;

Future<bool> _unavailablePrompt() async => false;
