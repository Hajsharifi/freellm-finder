import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/features/home/model_filter.dart';

/// The key-value contract the filter store needs.
///
/// The production implementation is `SharedPreferences`; the tests use a map.
/// Keeping the contract this small is what makes the store testable without a
/// plugin.
abstract interface class KeyValueStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

/// Shared preferences as a [KeyValueStore], read once and cached.
///
/// `SharedPreferences.getInstance()` resolves to the same instance every time,
/// so the adapter awaits it once and keeps it: a save that started before the
/// first read must not open a second copy of the same file.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore([SharedPreferences? existing]) : _existing = existing;

  final SharedPreferences? _existing;
  SharedPreferences? _cached;

  Future<SharedPreferences?> get _prefs async {
    if (_existing != null) return _existing;
    final cached = _cached;
    if (cached != null) return cached;
    try {
      final prefs = await SharedPreferences.getInstance();
      _cached = prefs;
      return prefs;
    } catch (_) {
      // Without the platform storage the app keeps the filter in memory.
      return null;
    }
  }

  @override
  Future<String?> getString(String key) async {
    final prefs = await _prefs;
    return prefs?.getString(key);
  }

  @override
  Future<void> setString(String key, String value) async {
    final prefs = await _prefs;
    await prefs?.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await _prefs;
    await prefs?.remove(key);
  }
}

/// Remembers the home filter and the sort order between app runs.
///
/// The user sets up "no credit card, vision, sorted by context" once and
/// expects the list to open the same way tomorrow. A filter that resets on
/// every restart makes the search field feel like a toy.
class FilterStore {
  const FilterStore(this._store);

  /// The version of the stored shape. Bumping it drops the old row instead of
  /// trying to read a shape the current filter no longer has.
  static const int formatVersion = 1;

  static const String _key = 'home_filter_v1';

  final KeyValueStore _store;

  /// Reads the stored filter, or the default when nothing usable is stored.
  Future<ModelFilter> load() async {
    final raw = await _store.getString(_key);
    if (raw == null || raw.trim().isEmpty) return const ModelFilter();
    return decodeFilter(raw) ?? const ModelFilter();
  }

  /// Stores [filter]; a default filter removes the row.
  Future<void> save(ModelFilter? filter) async {
    if (filter == null || filter.isEmpty) {
      await _store.remove(_key);
      return;
    }
    await _store.setString(_key, encodeFilter(filter));
  }

  /// Reads back the row [encodeFilter] wrote, or `null` when it is unusable.
  ///
  /// A filter from a future version is refused, not half-read: a filter that
  /// silently drops a field is worse than the default.
  static Future<ModelFilter?> loadFrom(KeyValueStore store) async {
    final raw = await store.getString(_key);
    if (raw == null || raw.trim().isEmpty) return null;
    return decodeFilter(raw);
  }

  static String encodeFilter(ModelFilter filter) {
    return jsonEncode(<String, dynamic>{
      'version': formatVersion,
      'providers': filter.providerSlugs.toList()..sort(),
      'noCreditCard': filter.noCreditCardOnly,
      'verified': filter.verifiedOnly,
      'favorites': filter.favoritesOnly,
      'modalities': filter.modalities.toList()..sort(),
      'sort': filter.sort.name,
    });
  }

  static ModelFilter? decodeFilter(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final map = decoded.cast<String, Object?>();
    if (map['version'] != formatVersion) return null;

    final sortName = map['sort'];
    final sort = ModelSort.values.firstWhere(
      (value) => value.name == sortName,
      orElse: () => ModelSort.score,
    );
    return ModelFilter(
      providerSlugs: _stringSet(map['providers']),
      noCreditCardOnly: map['noCreditCard'] == true,
      verifiedOnly: map['verified'] == true,
      favoritesOnly: map['favorites'] == true,
      modalities: _stringSet(map['modalities']),
      sort: sort,
    );
  }

  static Set<String> _stringSet(Object? value) {
    if (value is! List) return const <String>{};
    return value.whereType<String>().where((entry) => entry.isNotEmpty).toSet();
  }
}
