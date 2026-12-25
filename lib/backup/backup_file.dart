import 'package:flutter/services.dart';

/// Saving and opening backup files through the Android document picker.
///
/// The user chooses where the file goes (Downloads, a cloud drive, a USB
/// stick) and which file to restore, so the app needs no storage permission.
/// On a platform without the native side this returns null/false and the
/// clipboard flows remain available.
class BackupFile {
  static const MethodChannel _channel =
      MethodChannel('com.freellm.finder/backup_file');

  /// Asks the user where to save [content] as [fileName].
  ///
  /// Returns true when the file was written, false when the user cancelled
  /// or the platform cannot save files.
  static Future<bool> saveTextFile(String fileName, String content) async {
    try {
      final saved = await _channel.invokeMethod<bool>(
        'saveTextFile',
        <String, dynamic>{'fileName': fileName, 'content': content},
      );
      return saved ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Asks the user for a backup file and returns its text, or null when the
  /// user cancelled or the platform cannot open files.
  static Future<String?> openTextFile() async {
    try {
      return await _channel.invokeMethod<String>('openTextFile');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
