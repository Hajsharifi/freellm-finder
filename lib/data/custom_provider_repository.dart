import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// Thrown when a custom provider could not be deleted and its API key could
/// not be written back to the secure storage.
///
/// The provider itself is still there; only the key is lost, so the user has
/// to enter it again.
class CustomProviderKeyLostException implements Exception {
  const CustomProviderKeyLostException();

  @override
  String toString() => 'The custom provider key could not be restored';
}

/// Stores, loads and deletes the user's custom providers.
///
/// A custom provider is a provider the user defined by hand: it has its own
/// base URL, API format and model list, and it is merged into the catalog
/// provider list at read time.
class CustomProviderRepository {
  CustomProviderRepository({required AppDatabase db, required KeyStore keys})
      : _db = db,
        _keys = keys;

  final AppDatabase _db;
  final KeyStore _keys;

  /// The prefix every custom provider slug starts with.
  static const String slugPrefix = 'custom-';

  /// Emits every custom provider, oldest first.
  Stream<List<ProviderInfo>> watch() {
    return _db.select(_db.customProviders).watch().map(
          (rows) => rows.map(providerFromRow).toList(),
        );
  }

  /// Inserts or updates a custom provider and returns the stored value.
  ///
  /// When [slug] is null a unique slug is derived from [name]. An update
  /// keeps the original creation time.
  Future<ProviderInfo> save({
    required String name,
    required String baseUrl,
    required String apiFormat,
    required List<String> modelIds,
    String? authHeader,
    bool requiresKey = true,
    String? slug,
  }) async {
    final trimmedName = name.trim();
    final trimmedBaseUrl = baseUrl.trim();
    final trimmedHeader = authHeader?.trim();
    final models = _uniqueModelIds(modelIds);

    final targetSlug = slug?.trim().isNotEmpty == true
        ? slug!.trim()
        : await _uniqueSlug(trimmedName);

    final existing = await (_db.select(_db.customProviders)
          ..where((table) => table.slug.equals(targetSlug)))
        .getSingleOrNull();

    await _db.into(_db.customProviders).insertOnConflictUpdate(
          CustomProvidersCompanion.insert(
            slug: targetSlug,
            name: trimmedName,
            baseUrl: trimmedBaseUrl,
            apiFormat: apiFormat,
            modelIds: jsonEncode(models),
            authHeader: Value(
              trimmedHeader == null || trimmedHeader.isEmpty
                  ? null
                  : trimmedHeader,
            ),
            requiresKey: Value(requiresKey),
            createdAt: existing?.createdAt ?? DateTime.now(),
          ),
        );

    return ProviderInfo(
      slug: targetSlug,
      name: trimmedName,
      baseUrl: trimmedBaseUrl,
      status: StringsFa.customProviderStatus,
      freeModelsCount: models.length,
      verifiedProtocols: const <String>[],
      isCustom: true,
      apiFormat: apiFormat,
      modelIds: models,
      authHeader:
          trimmedHeader == null || trimmedHeader.isEmpty ? null : trimmedHeader,
      requiresKey: requiresKey,
    );
  }

  /// Deletes a custom provider with its key and its probe history.
  ///
  /// The key is removed first: when the secure storage is unavailable nothing
  /// is deleted at all, and no orphaned key is left behind in the key store.
  /// If the database cleanup fails afterwards, the key is written back so the
  /// credential is not lost.
  Future<void> delete(String slug) async {
    final storedKey = await _keys.read(slug);
    await _keys.delete(slug);
    try {
      await _db.transaction(() async {
        await (_db.delete(_db.customProviders)
              ..where((table) => table.slug.equals(slug)))
            .go();
        await (_db.delete(_db.liveModels)
              ..where((table) => table.providerSlug.equals(slug)))
            .go();
        await (_db.delete(_db.probes)
              ..where((table) => table.rowId.like('custom:$slug:%')))
            .go();
      });
    } catch (_) {
      // Put the key back so a failed delete does not lose the credential.
      if (storedKey != null && storedKey.trim().isNotEmpty) {
        try {
          await _keys.save(slug, storedKey);
        } catch (_) {
          // The key is gone and cannot be written back: the user has to enter
          // it again, so the failure is reported instead of being swallowed.
          throw const CustomProviderKeyLostException();
        }
      }
      rethrow;
    }
  }

  /// Trims the model IDs, drops the empty ones and removes duplicates.
  ///
  /// A duplicate model ID would be probed twice and would break the live-model
  /// table, whose primary key is the provider slug plus the model ID.
  static List<String> _uniqueModelIds(List<String> modelIds) {
    final seen = <String>{};
    final unique = <String>[];
    for (final id in modelIds) {
      final trimmed = id.trim();
      if (trimmed.isEmpty) continue;
      if (!seen.add(trimmed)) continue;
      unique.add(trimmed);
    }
    return unique;
  }

  /// Builds a unique slug for [name].
  ///
  /// The slug is `custom-<ascii-name>`; duplicates get a `-2`, `-3`, ... suffix.
  static String buildSlug(String name, Set<String> existingSlugs) {
    final ascii = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp('^-+|-+\$'), '');
    final base = ascii.isEmpty ? 'provider' : ascii;

    var candidate = '$slugPrefix$base';
    var suffix = 2;
    while (existingSlugs.contains(candidate)) {
      candidate = '$slugPrefix$base-$suffix';
      suffix++;
    }
    return candidate;
  }

  /// Converts a stored row into the domain model.
  static ProviderInfo providerFromRow(CustomProviderRow row) {
    final models = _decodeModelIds(row.modelIds);
    return ProviderInfo(
      slug: row.slug,
      name: row.name,
      baseUrl: row.baseUrl,
      status: StringsFa.customProviderStatus,
      freeModelsCount: models.length,
      verifiedProtocols: const <String>[],
      isCustom: true,
      apiFormat: row.apiFormat,
      modelIds: models,
      authHeader: row.authHeader,
      requiresKey: row.requiresKey,
    );
  }

  static List<String> _decodeModelIds(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>[];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return const <String>[];
    }
  }

  Future<String> _uniqueSlug(String name) async {
    final existing = await _db.select(_db.customProviders).get();
    return buildSlug(
      name,
      existing.map((row) => row.slug).toSet(),
    );
  }
}
