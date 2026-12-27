import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show Value;
import 'package:http/http.dart' as http;

import 'package:freellm_finder/backup/encrypted_backup.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

/// Secure automatic sync of providers/keys with Arash's own server.
///
/// The server (his machine only, behind HTTPS) stores nothing but the
/// passphrase-encrypted envelope this app already uses for backups
/// (AES-256-GCM + PBKDF2). The passphrase is entered by the user here and
/// on the server terminal; it never leaves either device. Merging never
/// deletes a key or provider: a deletion on one side is not propagated,
/// it must be done by hand on both sides.
class SyncSettings {
  const SyncSettings({required this.serverUrl, required this.passphrase});

  final String serverUrl;
  final String passphrase;

  bool get isConfigured =>
      serverUrl.trim().isNotEmpty &&
      passphrase.length >= EncryptedBackup.minPassphraseLength;
}

/// Why a sync failed, so the UI can say the real reason in Persian instead
/// of one generic message.
enum SyncErrorKind {
  notConfigured,
  wrongPassphrase,
  network,
  timeout,
  decrypt,
  server,
}

class SyncException implements Exception {
  const SyncException(this.kind, [this.detail]);
  final SyncErrorKind kind;
  final String? detail;
  @override
  String toString() => 'SyncException($kind, $detail)';
}

class SyncResult {
  const SyncResult({
    required this.pulledKeys,
    required this.pushedKeys,
    required this.addedProviders,
    required this.at,
  });

  final int pulledKeys;
  final int pushedKeys;
  final int addedProviders;
  final DateTime at;
}

/// Pure merge of two key maps. Newest timestamp wins; a key present on
/// only one side is kept (deletions never propagate).
Map<String, String> mergeKeys(
  Map<String, String> local,
  Map<String, int> localUpdatedAt,
  Map<String, String> remote,
  Map<String, int> remoteUpdatedAt,
) {
  final merged = <String, String>{...local};
  for (final entry in remote.entries) {
    final existing = merged[entry.key];
    if (existing == null || existing == entry.value) {
      merged[entry.key] = entry.value;
      continue;
    }
    final localT = localUpdatedAt[entry.key] ?? 0;
    final remoteT = remoteUpdatedAt[entry.key] ?? 0;
    if (remoteT >= localT) merged[entry.key] = entry.value;
  }
  return merged;
}

class SyncService {
  SyncService({
    required AppDatabase db,
    required KeyStore keys,
    required SecureStorageAdapter storage,
    http.Client? client,
  }) : _db = db,
       _keys = keys,
       _storage = storage,
       _client = client ?? http.Client();

  final AppDatabase _db;
  final KeyStore _keys;
  final SecureStorageAdapter _storage;
  final http.Client _client;

  static const String _urlKey = 'sync_server_url';
  static const String _passKey = 'sync_passphrase';
  static const String _lastKey = 'sync_last_at';
  static const String _updatedKey = 'sync_key_updated_at';

  Future<SyncSettings> loadSettings() async {
    return SyncSettings(
      serverUrl: (await _storage.read(_urlKey) ?? '').trim(),
      passphrase: (await _storage.read(_passKey) ?? '').trim(),
    );
  }

  Future<void> saveSettings(SyncSettings settings) async {
    await _storage.write(_urlKey, settings.serverUrl.trim());
    await _storage.write(_passKey, settings.passphrase.trim());
  }

  Future<DateTime?> lastSyncAt() async {
    final raw = await _storage.read(_lastKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<String> _token(String passphrase) async {
    final hash = await Sha256().hash(utf8.encode('$passphrase:freellm-sync'));
    return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<Map<String, int>> _localUpdatedAt() async {
    try {
      final raw = await _storage.read(_updatedKey);
      if (raw == null) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  /// One full sync: pull server state, merge locally, push merged state.
  Future<SyncResult> syncNow() async {
    final settings = await loadSettings();
    if (!settings.isConfigured) {
      throw const SyncException(SyncErrorKind.notConfigured);
    }
    var base = settings.serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (!base.startsWith('http://') && !base.startsWith('https://')) {
      base = 'https://$base';
    }
    final headers = <String, String>{
      'X-Sync-Token': await _token(settings.passphrase),
    };

    final pull = await _request(
      () => _client
          .get(Uri.parse('$base/pull'), headers: headers)
          .timeout(const Duration(seconds: 30)),
    );
    final remote = await _decryptMap(pull.body, settings.passphrase);
    final remoteKeys = _stringMap(remote['keys']);
    final remoteUpdated = _intMap(remote['keyUpdatedAt']);

    final localKeys = await _keys.exportAll();
    final localUpdated = await _localUpdatedAt();
    final merged = mergeKeys(
      localKeys,
      localUpdated,
      remoteKeys,
      remoteUpdated,
    );

    var pulled = 0;
    for (final entry in merged.entries) {
      if (localKeys[entry.key] != entry.value) {
        await _keys.save(entry.key, entry.value);
        pulled++;
      }
    }
    final addedProviders = await _mergeCustomProviders(
      remote['customProviders'],
    );

    // Push the merged state back so app-side additions reach OpenChamber.
    final payload = <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'keys': merged,
      'keyUpdatedAt': <String, int>{
        for (final slug in merged.keys)
          slug: _max(localUpdated[slug] ?? 0, remoteUpdated[slug] ?? 0),
      },
      'customProviders': await _localCustomProviders(),
    };
    final envelope = await EncryptedBackup.encrypt(
      jsonEncode(payload),
      settings.passphrase,
    );
    final push = await _request(
      () => _client
          .post(
            Uri.parse('$base/push'),
            headers: {...headers, 'Content-Type': 'application/json'},
            body: envelope,
          )
          .timeout(const Duration(seconds: 30)),
    );
    final reply = await _decryptMap(push.body, settings.passphrase);
    final result = reply['result'] as Map<String, dynamic>? ?? const {};

    final now = DateTime.now();
    await _storage.write(_lastKey, now.toIso8601String());
    return SyncResult(
      pulledKeys: pulled,
      pushedKeys: (result['appliedKeys'] as num?)?.toInt() ?? 0,
      addedProviders:
          addedProviders + ((result['addedProviders'] as num?)?.toInt() ?? 0),
      at: now,
    );
  }

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    final http.Response response;
    try {
      response = await send();
    } on TimeoutException {
      throw const SyncException(SyncErrorKind.timeout);
    } on SocketException catch (e) {
      throw SyncException(SyncErrorKind.network, e.message);
    } on http.ClientException catch (e) {
      throw SyncException(SyncErrorKind.network, e.message);
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const SyncException(SyncErrorKind.wrongPassphrase);
    }
    if (response.statusCode != 200) {
      throw SyncException(SyncErrorKind.server, 'HTTP ${response.statusCode}');
    }
    return response;
  }

  Future<Map<String, dynamic>> _decryptMap(
    String body,
    String passphrase,
  ) async {
    try {
      return jsonDecode(await EncryptedBackup.decrypt(body, passphrase))
          as Map<String, dynamic>;
    } catch (_) {
      throw const SyncException(SyncErrorKind.decrypt);
    }
  }

  /// Best-effort sync used on app launch; silent when not configured.
  Future<void> syncOnLaunch() async {
    try {
      final settings = await loadSettings();
      if (settings.isConfigured) await syncNow();
    } catch (_) {
      // Offline or server down: the next launch/manual sync retries.
    }
  }

  Future<int> _mergeCustomProviders(Object? raw) async {
    if (raw is! List) return 0;
    var added = 0;
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final slug = item['slug'];
      final baseUrl = item['baseUrl'];
      if (slug is! String || slug.isEmpty || baseUrl is! String) continue;
      final appSlug = slug.startsWith(CustomProviderRepository.slugPrefix)
          ? slug
          : '${CustomProviderRepository.slugPrefix}$slug';
      final existing = await (_db.select(
        _db.customProviders,
      )..where((t) => t.slug.equals(appSlug))).getSingleOrNull();
      if (existing != null) continue;
      final models = item['modelIds'];
      await _db
          .into(_db.customProviders)
          .insert(
            CustomProvidersCompanion.insert(
              slug: appSlug,
              name: (item['name'] as String?) ?? slug,
              baseUrl: baseUrl,
              apiFormat: (item['apiFormat'] as String?) ?? 'openai-chat',
              modelIds: jsonEncode(
                models is List ? models.whereType<String>().toList() : [],
              ),
              authHeader: const Value(null),
              requiresKey: Value(item['requiresKey'] != false),
              createdAt: DateTime.now(),
            ),
          );
      // The server key for this provider arrives under the server slug;
      // mirror it under the app slug so the provider is usable at once.
      final key = await _keys.read(slug);
      if (key != null) await _keys.save(appSlug, key);
      added++;
    }
    return added;
  }

  Future<List<Map<String, dynamic>>> _localCustomProviders() async {
    final rows = await _db.select(_db.customProviders).get();
    return [
      for (final row in rows)
        <String, dynamic>{
          'slug': row.slug,
          'name': row.name,
          'baseUrl': row.baseUrl,
          'apiFormat': row.apiFormat,
          'modelIds': _decodeModels(row.modelIds),
          'authHeader': row.authHeader,
          'requiresKey': row.requiresKey,
        },
    ];
  }

  static List<String> _decodeModels(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded.whereType<String>().toList() : [];
    } catch (_) {
      return [];
    }
  }

  static Map<String, String> _stringMap(Object? raw) {
    if (raw is! Map) return {};
    return {
      for (final e in raw.entries)
        if (e.value is String) '${e.key}': e.value as String,
    };
  }

  static Map<String, int> _intMap(Object? raw) {
    if (raw is! Map) return {};
    return {
      for (final e in raw.entries)
        if (e.value is num) '${e.key}': (e.value as num).toInt(),
    };
  }

  static int _max(int a, int b) => a > b ? a : b;
}
