import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:freellm_finder/data/catalog_diff.dart';
import 'package:freellm_finder/data/catalog_snapshot_codec.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/freellm_html_source.dart';
import 'package:freellm_finder/data/sources/models_json_source.dart';
import 'package:freellm_finder/data/sources/status_json_source.dart';

/// Immutable view of the cached catalog.
class CatalogSnapshot {
  const CatalogSnapshot({
    required this.providers,
    required this.models,
    required this.sourceUpdatedAt,
    required this.isStale,
    required this.staleReason,
  });

  final List<ProviderInfo> providers;
  final List<FreeModel> models;
  final DateTime? sourceUpdatedAt;
  final bool isStale;
  final String? staleReason;
}

/// Refreshes the catalog from the network and caches it in [AppDatabase].
///
/// The first source is the project's own catalog API on Altare, which serves
/// the same snapshot shape as the bundled asset and supports ETag/304, so a
/// refresh with no catalog change costs one tiny request. When the API is
/// unavailable the repository degrades gracefully through the live upstream
/// sources, the thin `models.json` fallback, and finally the bundled
/// `assets/catalog_snapshot.json` snapshot. Fallback snapshots are marked
/// stale and carry a human-readable [CatalogSnapshot.staleReason].
class CatalogRepository {
  CatalogRepository({
    required AppDatabase db,
    required http.Client httpClient,
    Future<String> Function()? snapshotLoader,
  }) : _db = db,
       _httpClient = httpClient,
       _snapshotLoader = snapshotLoader ?? _loadBundledSnapshot;

  // freellm.net no longer serves /status.json (404 since at least
  // 2026-12-24); the same document is published in the awesome-freellm-apis
  // repository. The models.json fallback likewise moved under data/.
  static const String statusUrl =
      'https://raw.githubusercontent.com/open-free-llm-api/awesome-freellm-apis/main/status.json';
  static const String modelsHtmlUrl = 'https://freellm.net/models/';
  static const String modelsJsonUrl =
      'https://raw.githubusercontent.com/open-free-llm-api/free-llm-models/main/data/models.json';

  /// The project's catalog API (Altare). Serves the bundled snapshot shape
  /// at /catalog with ETag support; freshness is its `sourceUpdatedAt`.
  static const String catalogApiUrl =
      'https://freellm-api.go.altare.global/catalog';

  static const String _sourceUpdatedAtKey = 'sourceUpdatedAt';
  static const String _isStaleKey = 'isStale';
  static const String _staleReasonKey = 'staleReason';
  static const String _seenModelIdsKey = 'seen_model_ids';
  static const String _newModelIdsKey = 'new_model_ids';
  static const String _previousCatalogKey = 'previous_catalog';
  static const String _catalogApiEtagKey = 'catalog_api_etag';

  /// How many entries the changed-catalog report shows before it folds.
  ///
  /// The home card carries the headline; the whole report lives on its own
  /// screen, so the card only needs the first rows.
  static const int catalogDiffPreviewLimit = 5;

  /// A healthy freellm table has hundreds of rows. A much smaller parse means
  /// the page markup changed, so the result is treated as a failure.
  static const int minHealthyModelCount = 100;

  /// Providers removed from the catalog because they offer no usable free
  /// API access (checked 2026-12-27): Perch AI has no public API, Chutes.ai
  /// has no free tier, Grok (xAI) has neither a free tier nor signup credit,
  /// and Mistral's Free mode has no API usage (requests return 402 until
  /// billing/prepaid credit is enabled). Cerebras is excluded preventively:
  /// it only offers a $5/30-day trial after adding a verified payment
  /// method, with no renewing free plan, so it must never be presented as
  /// free. Filtered on every write and read so an upstream refresh cannot
  /// bring them back.
  static const Set<String> excludedProviderSlugs = <String>{
    'perch-ai',
    'chutes-ai',
    'grok-(xai)',
    'mistral-ai',
    'cerebras',
  };

  final AppDatabase _db;
  final http.Client _httpClient;
  final Future<String> Function() _snapshotLoader;

  /// Emits the cached catalog whenever the underlying tables change.
  Stream<CatalogSnapshot> watch() {
    return _combineLatest3(
      _db.select(_db.providers).watch(),
      _db.select(_db.models).watch(),
      _db.select(_db.meta).watch(),
      (List<Provider> providers, List<ModelRow> models, List<MetaRow> meta) {
        final metaMap = <String, String>{
          for (final row in meta) row.key: row.value,
        };
        final staleReason = metaMap[_staleReasonKey];
        return CatalogSnapshot(
          providers: providers
              .map(_providerFromRow)
              .where((p) => !excludedProviderSlugs.contains(p.slug))
              .toList(),
          models: models
              .map(_modelFromRow)
              .where((m) => !excludedProviderSlugs.contains(m.providerSlug))
              .toList(),
          sourceUpdatedAt: DateTime.tryParse(
            metaMap[_sourceUpdatedAtKey] ?? '',
          ),
          isStale: metaMap[_isStaleKey] == 'true',
          staleReason: staleReason == null || staleReason.isEmpty
              ? null
              : staleReason,
        );
      },
    );
  }

  /// Fetches the live catalog, falling back to cached/asset data on failure.
  Future<CatalogSnapshot> refresh() async {
    final fromApi = await _tryCatalogApi();
    if (fromApi != null) {
      return fromApi;
    }

    final statusBody = await _tryFetch(statusUrl);
    final htmlBody = await _tryFetch(modelsHtmlUrl);

    // Guard against a silently broken parser: a tiny result is treated as a
    // failure so the app falls back instead of showing an almost-empty list.
    List<FreeModel>? htmlModels;
    if (htmlBody != null) {
      final parsed = FreellmHtmlSource.parse(htmlBody);
      if (parsed.length >= minHealthyModelCount) {
        htmlModels = parsed;
      }
    }

    // Freshness is the date the source claims for its catalog, never the
    // moment of fetching: a refresh today of a week-old catalog must still
    // read as a week old.
    final statusUpdatedAt = statusBody == null
        ? null
        : StatusJsonSource.parseUpdatedAt(statusBody);

    if (statusBody != null && htmlModels != null) {
      final providers = StatusJsonSource.parse(statusBody);
      final updatedAt = statusUpdatedAt ?? DateTime.now().toUtc();
      await _writeCatalog(
        providers,
        htmlModels,
        updatedAt,
        isStale: false,
        staleReason: null,
      );
      return CatalogSnapshot(
        providers: providers,
        models: htmlModels,
        sourceUpdatedAt: updatedAt,
        isStale: false,
        staleReason: null,
      );
    }

    List<ProviderInfo>? providers;
    if (statusBody != null) {
      providers = StatusJsonSource.parse(statusBody);
    }

    List<FreeModel>? models;
    String? staleReason;
    DateTime? updatedAt;

    if (htmlModels != null) {
      models = htmlModels;
      staleReason = 'status.json unavailable';
      // Models are live but providers come from the cache, so the catalog is
      // only as fresh as the stored date; do not claim today.
      updatedAt = statusUpdatedAt ?? await _readStoredSourceUpdatedAt();
    } else {
      final modelsJsonBody = await _tryFetch(modelsJsonUrl);
      if (modelsJsonBody != null) {
        models = ModelsJsonSource.parse(modelsJsonBody);
        // The fallback document is usually far older than the provider list;
        // its own date is the honest freshness of the combined catalog.
        updatedAt =
            ModelsJsonSource.parseUpdatedAt(modelsJsonBody) ?? statusUpdatedAt;
        staleReason = htmlBody != null
            ? 'پارسر HTML تعداد غیرعادی کمی ردیف برگرداند'
            : 'freellm.net models page unavailable; using models.json fallback';
      }
    }

    if (models == null) {
      return _loadAssetSnapshot('network unavailable');
    }

    providers ??= await _readProviders();
    if (providers.isEmpty) {
      return _loadAssetSnapshot('network unavailable');
    }

    final effectiveUpdatedAt = updatedAt ?? DateTime.now().toUtc();
    await _writeCatalog(
      providers,
      models,
      effectiveUpdatedAt,
      isStale: true,
      staleReason: staleReason,
    );
    return CatalogSnapshot(
      providers: providers,
      models: models,
      sourceUpdatedAt: effectiveUpdatedAt,
      isStale: true,
      staleReason: staleReason,
    );
  }

  /// Tries the catalog API first. Returns null on any failure so the caller
  /// falls through to the upstream sources and bundled asset.
  Future<CatalogSnapshot?> _tryCatalogApi() async {
    try {
      final etag = await _getMeta(_catalogApiEtagKey);
      final response = await _httpClient
          .get(
            Uri.parse(catalogApiUrl),
            headers: <String, String>{
              if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 304) {
        // Unchanged since the last API refresh: the database already holds
        // exactly this catalog, so keep it and report its stored freshness.
        final providers = await _readProviders();
        final models = await _readModels();
        if (providers.isEmpty || models.isEmpty) {
          return null;
        }
        await _setMeta(_isStaleKey, 'false');
        await _setMeta(_staleReasonKey, '');
        return CatalogSnapshot(
          providers: providers,
          models: models,
          sourceUpdatedAt: await _readStoredSourceUpdatedAt(),
          isStale: false,
          staleReason: null,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final data = CatalogSnapshotCodec.decode(response.body);
      // Same healthy-size guard as the HTML parser: a tiny payload means
      // something is wrong upstream, so do not replace a good catalog.
      if (data.providers.isEmpty || data.models.length < minHealthyModelCount) {
        return null;
      }
      final updatedAt = data.sourceUpdatedAt ?? DateTime.now().toUtc();
      await _writeCatalog(
        data.providers,
        data.models,
        updatedAt,
        isStale: false,
        staleReason: null,
      );
      final newEtag = response.headers['etag'];
      if (newEtag != null && newEtag.isNotEmpty) {
        await _setMeta(_catalogApiEtagKey, newEtag);
      }
      return CatalogSnapshot(
        providers: data.providers,
        models: data.models,
        sourceUpdatedAt: data.sourceUpdatedAt,
        isStale: false,
        staleReason: null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> _tryFetch(String url) async {
    try {
      final response = await _httpClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      return response.body;
    } catch (_) {
      return null;
    }
  }

  Future<CatalogSnapshot> _loadAssetSnapshot(String reason) async {
    try {
      final body = await _snapshotLoader();
      final data = CatalogSnapshotCodec.decode(body);
      final updatedAt = data.sourceUpdatedAt ?? DateTime.now().toUtc();
      await _writeCatalog(
        data.providers,
        data.models,
        updatedAt,
        isStale: true,
        staleReason: reason,
      );
      return CatalogSnapshot(
        providers: data.providers,
        models: data.models,
        sourceUpdatedAt: data.sourceUpdatedAt,
        isStale: true,
        staleReason: reason,
      );
    } catch (_) {
      return const CatalogSnapshot(
        providers: <ProviderInfo>[],
        models: <FreeModel>[],
        sourceUpdatedAt: null,
        isStale: true,
        staleReason: 'network unavailable',
      );
    }
  }

  Future<void> _writeCatalog(
    List<ProviderInfo> providers,
    List<FreeModel> models,
    DateTime updatedAt, {
    required bool isStale,
    required String? staleReason,
  }) async {
    providers = providers
        .where((p) => !excludedProviderSlugs.contains(p.slug))
        .toList();
    models = models
        .where((m) => !excludedProviderSlugs.contains(m.providerSlug))
        .toList();
    await _db.transaction(() async {
      // The catalog that is about to be replaced becomes the baseline of the
      // next "what changed" report.
      await _rememberCatalogForDiff();
      await _db.delete(_db.models).go();
      await _db.delete(_db.providers).go();
      await _db.batch((batch) {
        batch.insertAll(
          _db.providers,
          providers.map(_providerToCompanion).toList(),
        );
        batch.insertAll(_db.models, models.map(_modelToCompanion).toList());
      });
      await _setMeta(_sourceUpdatedAtKey, updatedAt.toUtc().toIso8601String());
      await _setMeta(_isStaleKey, isStale.toString());
      await _setMeta(_staleReasonKey, staleReason ?? '');

      // Only a healthy refresh updates the "new since last visit" markers, so
      // switching to a fallback source does not mark the whole catalog as new.
      if (!isStale) {
        final currentIds = models.map((model) => model.rowId).toSet();
        final seenRaw = await _getMeta(_seenModelIdsKey);
        final seenIds = seenRaw == null
            ? <String>{}
            : (jsonDecode(seenRaw) as List<dynamic>).cast<String>().toSet();
        final newIds = seenIds.isEmpty
            ? <String>{}
            : currentIds.difference(seenIds);
        await _setMeta(_newModelIdsKey, jsonEncode(newIds.toList()));
        await _setMeta(_seenModelIdsKey, jsonEncode(currentIds.toList()));
      }
    });
  }

  /// Clears the "new since last visit" markers without touching the seen set.
  Future<void> markNewModelsSeen() => _setMeta(_newModelIdsKey, '[]');

  /// What changed since the snapshot stored before the last write.
  ///
  /// The memory is written by [_writeCatalog] every time the catalog is
  /// replaced, so the report survives an app restart: the user can leave the
  /// phone for a week and still be told what moved.
  Future<CatalogDiff> catalogDiff() async {
    final previousMemoryRaw = await _getMeta(_previousCatalogKey);
    final after = await _readModels();
    if (previousMemoryRaw == null || previousMemoryRaw.isEmpty) {
      return const CatalogDiff(hasPrevious: false);
    }
    return diffAgainstMemory(
      memory: decodeCatalogMemory(previousMemoryRaw),
      after: after,
    );
  }

  /// Remembers the current catalog as the baseline of the next diff.
  ///
  /// Only the fields the diff needs are stored, so the row stays small even
  /// with hundreds of entries. Called before the catalog is overwritten.
  Future<void> _rememberCatalogForDiff() async {
    final models = await _readModels();
    if (models.isEmpty) return;
    await _setMeta(_previousCatalogKey, encodeCatalogMemory(models));
  }

  Future<List<FreeModel>> _readModels() async {
    final rows = await _db.select(_db.models).get();
    return rows.map(_modelFromRow).toList(growable: false);
  }

  /// Forgets the remembered catalog, as part of "delete all data".
  Future<void> clearCatalogMemory() => (_db.delete(
    _db.meta,
  )..where((table) => table.key.equals(_previousCatalogKey))).go();

  Future<String?> _getMeta(String key) async {
    final row = await (_db.select(
      _db.meta,
    )..where((table) => table.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _setMeta(String key, String value) {
    return _db
        .into(_db.meta)
        .insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));
  }

  Future<DateTime?> _readStoredSourceUpdatedAt() async {
    final raw = await _getMeta(_sourceUpdatedAtKey);
    return raw == null ? null : DateTime.tryParse(raw)?.toUtc();
  }

  Future<List<ProviderInfo>> _readProviders() async {
    final rows = await _db.select(_db.providers).get();
    return rows.map(_providerFromRow).toList();
  }

  static Future<String> _loadBundledSnapshot() {
    return rootBundle.loadString('assets/catalog_snapshot.json');
  }

  static ProviderInfo _providerFromRow(Provider row) {
    return ProviderInfo(
      slug: row.slug,
      name: row.name,
      baseUrl: row.baseUrl,
      apiKeyUrl: row.apiKeyUrl,
      status: row.status,
      freeModelsCount: row.freeModelsCount,
      verifiedProtocols: (jsonDecode(row.verifiedProtocols) as List<dynamic>)
          .cast<String>(),
    );
  }

  static FreeModel _modelFromRow(ModelRow row) {
    return FreeModel(
      rowId: row.rowId,
      providerSlug: row.providerSlug,
      providerName: row.providerName,
      displayName: row.displayName,
      detailPath: row.detailPath,
      score: row.score,
      contextTokens: row.contextTokens,
      modalities: (jsonDecode(row.modalities) as List<dynamic>)
          .cast<String>()
          .toSet(),
      rateLimitText: row.rateLimitText,
      noCreditCard: row.noCreditCard,
      verified: row.verified,
      free: row.free,
      releasedAt: row.releasedAt,
      statusText: row.statusText,
    );
  }

  static ProvidersCompanion _providerToCompanion(ProviderInfo provider) {
    return ProvidersCompanion.insert(
      slug: provider.slug,
      name: provider.name,
      status: provider.status,
      freeModelsCount: provider.freeModelsCount,
      verifiedProtocols: jsonEncode(provider.verifiedProtocols),
      baseUrl: Value(provider.baseUrl),
      apiKeyUrl: Value(provider.apiKeyUrl),
    );
  }

  static ModelsCompanion _modelToCompanion(FreeModel model) {
    final modalities = model.modalities.toList()..sort();
    return ModelsCompanion.insert(
      rowId: model.rowId,
      providerSlug: model.providerSlug,
      providerName: model.providerName,
      displayName: model.displayName,
      detailPath: model.detailPath,
      modalities: jsonEncode(modalities),
      noCreditCard: model.noCreditCard,
      verified: model.verified,
      free: model.free,
      statusText: model.statusText,
      score: Value(model.score),
      contextTokens: Value(model.contextTokens),
      rateLimitText: Value(model.rateLimitText),
      releasedAt: Value(model.releasedAt),
    );
  }
}

Stream<R> _combineLatest3<A, B, C, R>(
  Stream<A> first,
  Stream<B> second,
  Stream<C> third,
  R Function(A, B, C) combine,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? firstSub;
  StreamSubscription<B>? secondSub;
  StreamSubscription<C>? thirdSub;

  A? latestA;
  B? latestB;
  C? latestC;
  var hasA = false;
  var hasB = false;
  var hasC = false;
  var doneCount = 0;

  void emit() {
    if (hasA && hasB && hasC) {
      controller.add(combine(latestA as A, latestB as B, latestC as C));
    }
  }

  void onDone() {
    doneCount++;
    if (doneCount == 3) {
      controller.close();
    }
  }

  controller = StreamController<R>(
    onListen: () {
      firstSub = first.listen(
        (value) {
          latestA = value;
          hasA = true;
          emit();
        },
        onError: (Object error, StackTrace stack) =>
            controller.addError(error, stack),
        onDone: onDone,
      );
      secondSub = second.listen(
        (value) {
          latestB = value;
          hasB = true;
          emit();
        },
        onError: (Object error, StackTrace stack) =>
            controller.addError(error, stack),
        onDone: onDone,
      );
      thirdSub = third.listen(
        (value) {
          latestC = value;
          hasC = true;
          emit();
        },
        onError: (Object error, StackTrace stack) =>
            controller.addError(error, stack),
        onDone: onDone,
      );
    },
    onCancel: () async {
      await firstSub?.cancel();
      await secondSub?.cancel();
      await thirdSub?.cancel();
    },
  );

  return controller.stream;
}
