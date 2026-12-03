import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists whether DNS-over-HTTPS is enabled.
class DohNotifier extends StateNotifier<bool> {
  DohNotifier() : super(false) {
    _load();
  }

  static const String _key = 'doh_enabled';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getBool(_key) ?? false;
    } catch (_) {
      // Keep the default when preferences are unavailable.
    }
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, value);
    } catch (_) {
      // Persisting is best-effort.
    }
  }
}

final dohProvider = StateNotifierProvider<DohNotifier, bool>((ref) {
  return DohNotifier();
});
