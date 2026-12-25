import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';

import 'package:freellm_finder/data/catalog_snapshot_codec.dart';
import 'package:freellm_finder/data/custom_provider_models.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/backup/encrypted_backup.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';

/// What an import did.
///
/// The keys that were refused are named, so the user is never told that
/// everything went in while a key was dropped on the way.
class BackupImportResult {
  const BackupImportResult({
    required this.probes,
    required this.skippedProviderSlugs,
  });

  /// The number of probes that were restored.
  final int probes;

  /// The names of the entries that were not stored as a key.
  ///
  /// A name is in this list when it has the shape of a provider but the app
  /// knows no provider with that name: the key would be invisible in the app
  /// and could never be removed from there.
  final List<String> skippedProviderSlugs;
}

/// Exports and imports the probe history, the custom providers and the keys.
///
/// A backup never carries an API key; the keys are exported on their own,
/// through [exportKeys], and only when the user asks for it explicitly.
class BackupService {
  BackupService({
    required AppDatabase db,
    required KeyStore keys,
    Future<Set<String>> Function()? bundledProviderSlugs,
    Future<void> Function()? ensureCatalogueReady,
    int minRedactionLength = defaultRedactionMinLength,
  })  : _db = db,
        _keys = keys,
        _minRedactionLength = minRedactionLength,
        _bundledProviderSlugs =
            bundledProviderSlugs ?? _loadBundledProviderSlugs,
        _ensureCatalogueReady = ensureCatalogueReady ?? _noCatalogueWait;

  final AppDatabase _db;
  final KeyStore _keys;

  /// The shortest token that is treated as a credential.
  final int _minRedactionLength;

  /// The provider slugs of the catalogue that ships with the app.
  final Future<Set<String>> Function() _bundledProviderSlugs;

  /// Makes sure the app knows every provider it is able to show.
  ///
  /// The catalogue is refreshed at start-up, and that refresh runs in the
  /// background: a provider that only the live catalogue knows is in none of
  /// the other sources while it is still running. The wait is bounded by the
  /// caller, so a slow network cannot block the import forever.
  final Future<void> Function() _ensureCatalogueReady;

  static const int formatVersion = 1;

  /// The names a backup envelope uses; they never name a provider.
  static const Set<String> _reservedNames = <String>{
    'version',
    'exportedat',
    'probes',
    'customproviders',
    'keys',
  };

  /// The shape of a provider slug.
  static final RegExp _slugPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._()/-]*$');

  /// Serializes the probe history and the custom providers.
  ///
  /// A backup never contains an API key: it is a plain document that can be
  /// shared or kept around, and a key may only live in the encrypted storage
  /// of the device it belongs to. The keys are exported on their own through
  /// [exportKeys], and only when the user asks for it explicitly.
  ///
  /// The free-form text of the history is cleaned before it is written: a
  /// provider can put the submitted credential into its answer, and that
  /// answer ends up in the history.
  Future<String> export() async {
    return const JsonEncoder.withIndent('  ')
        .convert(await _exportData(includeKeys: false));
  }

  /// The full backup — history, custom providers and every stored key —
  /// encrypted under [passphrase].
  ///
  /// This is the one form in which keys may leave the device as a file: the
  /// envelope is useless without the passphrase, so it can live in Downloads
  /// or a cloud drive. [importEncrypted] restores it.
  Future<String> exportEncrypted(String passphrase) async {
    final data = await _exportData(includeKeys: true);
    return EncryptedBackup.encrypt(
      const JsonEncoder.withIndent('  ').convert(data),
      passphrase,
    );
  }

  /// Restores a backup produced by [exportEncrypted].
  Future<BackupImportResult> importEncrypted(
    String envelopeJson,
    String passphrase,
  ) async {
    final plain = await EncryptedBackup.decrypt(envelopeJson, passphrase);
    return import(plain);
  }

  Future<Map<String, dynamic>> _exportData({required bool includeKeys}) async {
    final probes = await _db.select(_db.probes).get();
    final customProviders = await _db.select(_db.customProviders).get();
    final allKeys = await _keys.exportAll();
    final secrets = _secrets(allKeys.values);
    final data = <String, dynamic>{
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'probes': probes
          .map(
            (probe) => <String, dynamic>{
              'rowId': _clean(probe.rowId, secrets),
              'ok': probe.ok,
              'message': _clean(probe.message, secrets),
              'latencyMs': probe.latencyMs,
              'probedAt': probe.probedAt.toIso8601String(),
              'stage': _cleanNullable(probe.stage, secrets),
              'technicalDetail': _cleanNullable(probe.technicalDetail, secrets),
            },
          )
          .toList(),
      'customProviders': [
        for (final provider in customProviders)
          <String, dynamic>{
            'slug': _clean(provider.slug, secrets),
            'name': _clean(provider.name, secrets),
            'baseUrl': _cleanNullable(provider.baseUrl, secrets),
            'apiFormat': _clean(provider.apiFormat, secrets),
            'modelIds': _cleanAll(
              _decodeModelIds(provider.modelIds),
              secrets,
            ),
            'authHeader': _cleanNullable(provider.authHeader, secrets),
            'requiresKey': provider.requiresKey,
          },
      ],
      if (includeKeys) 'keys': allKeys,
    };
    return data;
  }

  /// Serializes the stored API keys on their own.
  ///
  /// The result is a plain-text key dump: a `{providerSlug: key}` mapping and
  /// nothing else. It is not a backup — it carries no history, no providers
  /// and no metadata — and [import] restores such a dump.
  Future<String> exportKeys() async {
    return const JsonEncoder.withIndent('  ').convert(await _keys.exportAll());
  }

  /// Imports a backup produced by [export], or a key dump produced by
  /// [exportKeys]. Returns what was restored and what was refused.
  Future<BackupImportResult> import(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup file');
    }

    var imported = 0;
    // A pasted file is untrusted input: its free-form text must not be able
    // to plant a credential in the history, so the keys of the dump and the
    // keys of the storage are treated as secrets while it is restored.
    final secrets = _secrets(<String>[
      ...(await _keys.exportAll()).values,
      ..._keyValues(decoded),
    ]);
    final probes = decoded['probes'];
    if (probes is List) {
      for (final item in probes) {
        if (item is! Map<String, dynamic>) continue;
        final rowId = item['rowId'];
        final ok = item['ok'];
        final message = item['message'];
        final latencyMs = item['latencyMs'];
        final probedAt = item['probedAt'];
        if (rowId is! String ||
            ok is! bool ||
            message is! String ||
            latencyMs is! int ||
            probedAt is! String) {
          continue;
        }
        final stage = item['stage'];
        final technicalDetail = item['technicalDetail'];
        await _db.into(_db.probes).insert(
              ProbesCompanion.insert(
                rowId: _clean(rowId, secrets),
                ok: ok,
                message: _clean(message, secrets),
                latencyMs: latencyMs,
                probedAt: DateTime.parse(probedAt),
                stage: Value(stage is String ? _clean(stage, secrets) : null),
                technicalDetail: Value(
                  _cleanNullable(
                    technicalDetail is String ? technicalDetail : null,
                    secrets,
                  ),
                ),
              ),
            );
        imported++;
      }
    }

    // The custom providers come first: a backup may carry the key of a
    // provider it also carries, and that provider has to be known before its
    // key can be accepted.
    await _importCustomProviders(decoded['customProviders'], secrets);

    final skippedProviderSlugs = <String>[];
    final keys = decoded['keys'];
    if (keys is Map<String, dynamic>) {
      await _importKeys(keys, skippedProviderSlugs);
    } else if (_isKeyDump(decoded)) {
      await _importKeys(decoded, skippedProviderSlugs);
    }

    return BackupImportResult(
      probes: imported,
      skippedProviderSlugs: skippedProviderSlugs,
    );
  }

  /// Whether [data] has the shape of a bare `{providerSlug: key}` dump.
  ///
  /// A backup always carries a version, a probe list or the custom providers,
  /// so a map that holds nothing but strings may be a key dump. Whether an
  /// entry really names a provider is decided by [_importKeys], which skips
  /// every slug that cannot be one.
  static bool _isKeyDump(Map<String, dynamic> data) {
    if (data.isEmpty) return false;
    return data.values.every((value) => value is String);
  }

  /// Whether [slug] can name a provider key.
  ///
  /// The catalogue slugs are lower-case words with dashes, a few of them with
  /// dots, slashes or parentheses (`grok-(xai)`), and a custom provider is
  /// `custom-<name>`. The names a backup envelope uses are reserved: they are
  /// never a provider, so a pasted envelope must not become a key.
  static bool isProviderSlug(String slug) {
    if (slug.isEmpty) return false;
    if (_reservedNames.contains(slug.toLowerCase())) return false;
    return _slugPattern.hasMatch(slug);
  }

  /// The slugs of the providers the app knows.
  ///
  /// A key is only useful when the app can show the provider it belongs to.
  /// The catalogue in the database and the custom providers of the user are
  /// the providers the app lists; the bundled snapshot is the catalogue the
  /// app falls back to while the network refresh is still running.
  Future<Set<String>> _knownProviderSlugs() async {
    // The catalogue decides what the app can show, so the refresh that runs
    // at start-up is awaited first: a provider that only the live catalogue
    // knows must not lose its key.
    await _ensureCatalogueReady();
    final catalogue = await _db.select(_db.providers).get();
    final custom = await _db.select(_db.customProviders).get();
    final bundled = await _bundledProviderSlugs();
    return <String>{
      for (final row in catalogue) row.slug,
      for (final row in custom) row.slug,
      ...bundled,
    };
  }

  /// Writes every non-empty key of [keys] to the secure storage.
  ///
  /// A key whose slug names no provider is skipped: the entry would be
  /// invisible in the app and could never be removed from there. The names of
  /// the skipped entries are collected in [skippedProviderSlugs], so the user
  /// can see which key did not make it.
  Future<void> _importKeys(
    Map<String, dynamic> keys,
    List<String> skippedProviderSlugs,
  ) async {
    final known = await _knownProviderSlugs();
    for (final entry in keys.entries) {
      final value = entry.value;
      if (value is! String || value.trim().isEmpty) continue;
      if (!isProviderSlug(entry.key)) continue;
      if (!known.contains(entry.key)) {
        skippedProviderSlugs.add(entry.key);
        continue;
      }
      await _keys.save(entry.key, value);
    }
  }

  /// Does not wait for the catalogue.
  static Future<void> _noCatalogueWait() async {}

  /// The provider slugs of the catalogue that ships with the app.
  ///
  /// The snapshot is the fallback the app itself uses when the network is not
  /// reachable, so its providers are known even before the first refresh has
  /// finished.
  static Future<Set<String>> _loadBundledProviderSlugs() async {
    try {
      final body = await rootBundle.loadString('assets/catalog_snapshot.json');
      return <String>{
        for (final provider in CatalogSnapshotCodec.decode(body).providers)
          provider.slug,
      };
    } catch (_) {
      // Without the asset only the providers of the database are known.
      return const <String>{};
    }
  }

  /// Restores the custom providers of a backup, upserting them by slug.
  ///
  /// The API key is never part of a backup's custom-provider section, so the
  /// key of a restored provider stays whatever the secure storage holds.
  Future<void> _importCustomProviders(Object? raw, List<String> secrets) async {
    if (raw is! List) return;

    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final slug = item['slug'];
      final name = item['name'];
      final baseUrl = item['baseUrl'];
      final apiFormat = item['apiFormat'];
      if (slug is! String ||
          slug.trim().isEmpty ||
          !slug.trim().startsWith(CustomProviderRepository.slugPrefix) ||
          name is! String ||
          baseUrl is! String ||
          apiFormat is! String) {
        continue;
      }

      final modelIds = item['modelIds'];
      final models = modelIds is List
          ? normalizeCustomModelIds(modelIds.whereType<String>().toList())
          : const <String>[];
      final authHeader = item['authHeader'];
      final requiresKey = item['requiresKey'];

      final existing = await (_db.select(_db.customProviders)
            ..where((table) => table.slug.equals(slug.trim())))
          .getSingleOrNull();

      await _db.into(_db.customProviders).insertOnConflictUpdate(
            CustomProvidersCompanion.insert(
              slug: _clean(slug.trim(), secrets),
              name: _clean(name, secrets),
              baseUrl: _clean(baseUrl, secrets),
              apiFormat: _clean(apiFormat, secrets),
              modelIds: jsonEncode(_cleanAll(models, secrets)),
              authHeader: Value(
                authHeader is String && authHeader.trim().isNotEmpty
                    ? _clean(authHeader.trim(), secrets)
                    : null,
              ),
              requiresKey: Value(requiresKey is bool ? requiresKey : true),
              createdAt: existing?.createdAt ?? DateTime.now(),
            ),
          );
    }
  }

  /// The key values of a dump, whether it is an envelope or a bare map.
  ///
  /// The probes of a dump are restored before its keys, so the values of the
  /// dump are the only secrets that are known while its text is cleaned.
  static List<String> _keyValues(Map<String, dynamic> decoded) {
    final keys = decoded['keys'];
    if (keys is Map<String, dynamic>) {
      return keys.values.whereType<String>().toList();
    }
    if (_isKeyDump(decoded)) {
      return decoded.entries
          .where((entry) => !_reservedNames.contains(entry.key.toLowerCase()))
          .map((entry) => entry.value)
          .whereType<String>()
          .toList();
    }
    return const <String>[];
  }

  /// The keys that must not appear in the backup, the longest one first.
  static List<String> _secrets(Iterable<String> values) {
    final secrets = values
        .where((value) => value.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return secrets;
  }

  /// [value] without any of the [secrets] and without a token that has the
  /// shape of a credential.
  ///
  /// The backup is a plain document that may be shared, so it carries no
  /// credential: a provider can put the submitted key into its answer, and
  /// the history keeps that answer.
  String _clean(String value, List<String> secrets) {
    var cleaned = value;
    for (final secret in secrets) {
      cleaned = redactSecret(cleaned, secret);
    }
    return redactOpaqueCredentials(cleaned, minLength: _minRedactionLength);
  }

  /// [_clean] for nullable values.
  String? _cleanNullable(String? value, List<String> secrets) {
    if (value == null) return null;
    return _clean(value, secrets);
  }

  /// [_clean] for a list of values.
  List<String> _cleanAll(List<String> values, List<String> secrets) {
    return [for (final value in values) _clean(value, secrets)];
  }

  /// Decodes the stored model list of a custom provider.
  static List<String> _decodeModelIds(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>[];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return const <String>[];
    }
  }
}
