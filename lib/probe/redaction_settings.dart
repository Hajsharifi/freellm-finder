import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/probe/probe_redaction.dart';

/// The user's choice for how long a token must be to be treated as a
/// credential.
///
/// A long model ID can look like a key when it mixes letters and digits, so
/// the threshold that decides what gets masked is the user's choice. The
/// default keeps the shared value; the user may lower it when their keys are
/// shorter than 32 characters.
class RedactionSettings extends StateNotifier<int> {
  RedactionSettings() : super(defaultRedactionMinLength) {
    load();
  }

  /// The preferences key the threshold is stored under.
  static const String storageKey = 'redaction_min_length';

  /// The threshold in use.
  int get minLength => state;

  /// Reads the stored threshold.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getInt(storageKey);
      if (value == null) return;
      state = _clamp(value);
    } catch (_) {
      // Keep the default when the preferences are unavailable.
    }
  }

  /// Stores [value] and uses it from now on.
  Future<void> setMinLength(int value) async {
    final clamped = _clamp(value);
    state = clamped;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(storageKey, clamped);
    } catch (_) {
      // Persisting is best-effort.
    }
  }

  static int _clamp(int value) {
    if (value < minRedactionMinLength) return minRedactionMinLength;
    if (value > maxRedactionMinLength) return maxRedactionMinLength;
    return value;
  }
}

/// The threshold that decides which token is treated as a credential.
final redactionSettingsProvider =
    StateNotifierProvider<RedactionSettings, int>((ref) {
  return RedactionSettings();
});
