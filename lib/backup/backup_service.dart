import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';

import 'package:freellm_finder/data/catalog_snapshot_codec.dart';
import 'package:freellm_finder/data/custom_provider_models.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

/// Exports and imports the probe history, the custom providers and the keys.
///
/// A backup never carries an API key; the keys are exported on their own,
/// through [exportKeys], and only when the user asks for it explicitly.
class BackupService {
  BackupService({
    required AppDatabase db,
    required KeyStore keys,
    Future<Set<String>> Function()? bundledProviderSlugs,
  })  : _db = db,
        _keys = keys,
        _bundledProviderSlugs =
            bundledProviderSlugs ?? _loadBundledProviderSlugs;

  final AppDatabase _db;
  final KeyStore _keys;

  /// The provider slugs of the catalogue that ships with the app.
  final Future<Set<String>> Function() _bundledProviderSlugs;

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
  Future<String> export() async {
    final probes = await _db.select(_db.probes).get();
    final customProviders = await _db.select(_db.customProviders).get();
    final data = <String, dynamic>{
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'probes': probes
          .map(
            (probe) => <String, dynamic>{
              'rowId': probe.rowId,
              'ok': probe.ok,
              'message': probe.message,
              'latencyMs': probe.latencyMs,
              'probedAt': probe.probedAt.toIso8601String(),
              'stage': probe.stage,
              'technicalDetail': probe.technicalDetail,
            },
          )
          .toList(),
      'customProviders': [
        for (final provider in customProviders)
          <String, dynamic>{
            'slug': provider.slug,
            'name': provider.name,
            'baseUrl': provider.baseUrl,
            'apiFormat': provider.apiFormat,
            'modelIds': _decodeModelIds(provider.modelIds),
            'authHeader': provider.authHeader,
            'requiresKey': provider.requiresKey,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(data);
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
  /// [exportKeys]. Returns the number of probes added.
  Future<int> import(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup file');
    }

    var imported = 0;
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
        await _db.into(_db.probes).insert(
              ProbesCompanion.insert(
                rowId: rowId,
                ok: ok,
                message: message,
                latencyMs: latencyMs,
                probedAt: DateTime.parse(probedAt),
                stage: Value(item['stage'] as String?),
                technicalDetail: Value(item['technicalDetail'] as String?),
              ),
            );
        imported++;
      }
    }

    // The custom providers come first: a backup may carry the key of a
    // provider it also carries, and that provider has to be known before its
    // key can be accepted.
    await _importCustomProviders(decoded['customProviders']);

    final keys = decoded['keys'];
    if (keys is Map<String, dynamic>) {
      await _importKeys(keys);
    } else if (_isKeyDump(decoded)) {
      await _importKeys(decoded);
    }

    return imported;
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
    final catalogue = await _db.select(_db.providers).get();
    final custom = await _db.select(_db.customProviders).get();
    return <String>{
      for (final row in catalogue) row.slug,
      for (final row in custom) row.slug,
      ...await _bundledProviderSlugs(),
    };
  }

  /// Writes every non-empty key of [keys] to the secure storage.
  ///
  /// A key whose slug names no provider is skipped: the entry would be
  /// invisible in the app and could never be removed from there.
  Future<void> _importKeys(Map<String, dynamic> keys) async {
    final known = await _knownProviderSlugs();
    for (final entry in keys.entries) {
      final value = entry.value;
      if (value is! String || value.trim().isEmpty) continue;
      if (!isProviderSlug(entry.key)) continue;
      if (!known.contains(entry.key)) continue;
      await _keys.save(entry.key, value);
    }
  }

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
  Future<void> _importCustomProviders(Object? raw) async {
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
              slug: slug.trim(),
              name: name,
              baseUrl: baseUrl,
              apiFormat: apiFormat,
              modelIds: jsonEncode(models),
              authHeader: Value(
                authHeader is String && authHeader.trim().isNotEmpty
                    ? authHeader.trim()
                    : null,
              ),
              requiresKey: Value(requiresKey is bool ? requiresKey : true),
              createdAt: existing?.createdAt ?? DateTime.now(),
            ),
          );
    }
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
