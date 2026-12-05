import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal secure-storage surface used by [KeyStore].
///
/// Wrapping the plugin behind this interface keeps [KeyStore] testable without
/// touching platform channels.
abstract interface class SecureStorageAdapter {
  Future<void> write(String key, String value);

  Future<String?> read(String key);

  Future<void> delete(String key);

  Future<Map<String, String>> readAll();
}

/// [SecureStorageAdapter] backed by `flutter_secure_storage`.
class FlutterSecureStorageAdapter implements SecureStorageAdapter {
  FlutterSecureStorageAdapter([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<Map<String, String>> readAll() => _storage.readAll();
}

/// Stores provider API keys in the platform's encrypted storage.
///
/// Key values are never logged and never included in thrown errors.
class KeyStore {
  KeyStore({required SecureStorageAdapter storage}) : _storage = storage;

  /// Prefix applied to every stored key so unrelated entries are ignored.
  static const String keyPrefix = 'api_key_';

  final SecureStorageAdapter _storage;

  String _storageKey(String providerSlug) => '$keyPrefix$providerSlug';

  /// Saves [key] for [providerSlug], replacing any existing value.
  ///
  /// Throws an [ArgumentError] when [key] is blank. The error never contains
  /// the key value.
  Future<void> save(String providerSlug, String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('API key must not be empty');
    }
    await _storage.write(_storageKey(providerSlug), trimmed);
  }

  /// Returns the stored key for [providerSlug], or null when none exists.
  Future<String?> read(String providerSlug) =>
      _storage.read(_storageKey(providerSlug));

  /// Removes the stored key for [providerSlug], if any.
  Future<void> delete(String providerSlug) =>
      _storage.delete(_storageKey(providerSlug));

  /// Slugs of providers that currently have a saved key.
  Future<Set<String>> savedProviderSlugs() async {
    final all = await _storage.readAll();
    return all.keys
        .where((key) => key.startsWith(keyPrefix))
        .map((key) => key.substring(keyPrefix.length))
        .where((slug) => slug.isNotEmpty)
        .toSet();
  }

  /// Returns every stored key as `{providerSlug: key}`.
  ///
  /// Used only for the explicit, user-initiated key dump, which is not a
  /// backup and never carries anything but the keys.
  Future<Map<String, String>> exportAll() async {
    final all = await _storage.readAll();
    return {
      for (final entry in all.entries)
        if (entry.key.startsWith(keyPrefix) &&
            entry.key.length > keyPrefix.length)
          entry.key.substring(keyPrefix.length): entry.value,
    };
  }
}
