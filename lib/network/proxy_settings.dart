import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists an optional HTTP proxy in `host:port` form.
class ProxyNotifier extends StateNotifier<String?> {
  ProxyNotifier() : super(null) {
    _load();
  }

  static const String _key = 'http_proxy';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getString(_key);
    } catch (_) {
      // Keep the default when preferences are unavailable.
    }
  }

  Future<void> setProxy(String? value) async {
    final trimmed = value?.trim();
    state = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (state == null) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, state!);
      }
    } catch (_) {
      // Persisting is best-effort.
    }
  }
}

final proxyProvider = StateNotifierProvider<ProxyNotifier, String?>((ref) {
  return ProxyNotifier();
});
