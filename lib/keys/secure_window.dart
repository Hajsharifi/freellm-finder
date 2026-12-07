import 'package:flutter/services.dart';

/// Keeps the screen out of screenshots and the recents thumbnail.
///
/// A key the user types on the keys screen is the one thing the app must not
/// let leave the device as an image, so the screen asks the platform for a
/// secure window while it is open. The request is best-effort: the flag only
/// exists on Android, and a window that cannot be secured must not lock the
/// user out of their own keys.
class SecureWindow {
  const SecureWindow(this._channel);

  /// The channel the Android activity listens on.
  static const MethodChannel _defaultChannel =
      MethodChannel('com.freellm.finder/secure_window');

  /// Builds a window over the platform channel.
  const SecureWindow.platform() : this(_defaultChannel);

  final MethodChannel _channel;

  /// Asks for a secure window, or drops the request when it is dropped.
  Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecure', <String, Object?>{
        'secure': secure,
      });
    } on PlatformException {
      // A platform without the flag (or an old build) keeps working: the flag
      // is a defence, not a requirement.
    } on MissingPluginException {
      // Same on a platform that has no such activity.
    }
  }
}
