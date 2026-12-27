import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:drift/drift.dart' show OrderingMode, OrderingTerm;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/services.dart' show rootBundle;

import 'package:freellm_finder/data/catalog_diff.dart';
import 'package:freellm_finder/data/data_wipe.dart';
import 'package:freellm_finder/data/key_audit_repository.dart';
import 'package:freellm_finder/keys/key_clipboard.dart';
import 'package:freellm_finder/data/usage_samples.dart';
import 'package:freellm_finder/features/home/filter_store.dart';
import 'package:freellm_finder/utils/usage_stats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:freellm_finder/app_version.dart';
import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/provider_merge.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/discovery/model_stability.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/data/db/app_database.dart' hide Provider;
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/provider_health.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/discovery/connection_check_service.dart';
import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/network/doh_resolver.dart';
import 'package:freellm_finder/network/doh_settings.dart';
import 'package:freellm_finder/network/proxy_settings.dart';
import 'package:freellm_finder/probe/capability_probe.dart';
import 'package:freellm_finder/probe/capability_service.dart';
import 'package:freellm_finder/probe/custom_provider_probe_service.dart';
import 'package:freellm_finder/probe/history_sanitizer.dart';
import 'package:freellm_finder/probe/probe_service.dart';
import 'package:freellm_finder/probe/redaction_settings.dart';
import 'package:freellm_finder/update/update_checker.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';
import 'package:freellm_finder/sync/sync_service.dart';

/// On-device SQLite cache. Opened lazily on first use.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.open();
  ref.onDispose(database.close);
  return database;
});

/// Shared HTTP client used by the catalog repository.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Catalog repository backed by the local cache and the live sources.
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    db: ref.watch(databaseProvider),
    httpClient: ref.watch(httpClientProvider),
  );
});

/// Emits the cached catalog whenever the underlying tables change.
final catalogProvider = StreamProvider<CatalogSnapshot>((ref) {
  return ref.watch(catalogRepositoryProvider).watch();
});

/// The refresh of the catalog that runs at start-up.
///
/// The app waits for it before it imports a key dump: a provider that only
/// the live catalogue knows must not lose its key. The refresh keeps running
/// in the background when the wait times out.
final catalogRefreshProvider = FutureProvider<CatalogSnapshot>((ref) async {
  try {
    return await ref.watch(catalogRepositoryProvider).refresh();
  } catch (_) {
    // The repository degrades gracefully on its own.
    return const CatalogSnapshot(
      providers: <ProviderInfo>[],
      models: <FreeModel>[],
      sourceUpdatedAt: null,
      isStale: true,
      staleReason: 'network unavailable',
    );
  }
});

/// Measured provider latency, uptime and outages bundled from llmlatency.dev.
///
/// The data is an asset so the UI never depends on a live request; refresh it
/// with `dart run tool/make_provider_health.dart`.
final providerHealthProvider = FutureProvider<ProviderHealthSnapshot>((
  ref,
) async {
  try {
    final body = await rootBundle.loadString('assets/provider_health.json');
    return ProviderHealthSnapshot.parse(body);
  } catch (_) {
    return ProviderHealthSnapshot.empty;
  }
});

/// Current home-screen filter state.
///
/// The filter is read from the store when the app starts and written back on
/// every change, so a filter survives a restart. The search query is part of
/// the state but is deliberately not stored: a text field that still holds last
/// week's words feels like a bug.
final filterProvider = StateNotifierProvider<FilterNotifier, ModelFilter>((
  ref,
) {
  return FilterNotifier(ref.watch(filterStoreProvider));
});

/// The key audit log: when each key was last used, never the key itself.
final keyAuditLogProvider = Provider<KeyAuditRepository>((ref) {
  return KeyAuditRepository(ref.watch(databaseProvider));
});

/// The audit entries the settings screen lists.
final keyAuditEntriesProvider = FutureProvider.autoDispose<List<KeyAuditEntry>>(
  (ref) async {
    final log = await ref.watch(keyAuditLogProvider).read();
    return log.asEntries;
  },
);

/// Whether the keys screen is behind the biometric lock.
///
/// The lock starts closed on purpose: the keys the user came to check are the
/// last thing that should be visible to whoever is holding the phone.
final keysLockedProvider = StateProvider<bool>((ref) => true);

/// Copies a key dump and takes it back out of the clipboard.
///
/// The clipboard is the one place a key leaves the app with the user's
/// blessing and stays without it, so the app keeps a timer running on it.
final keyClipboardGuardProvider = Provider<KeyClipboardGuard>((ref) {
  final guard = KeyClipboardGuard(
    setClipboard: (text) async => Clipboard.setData(ClipboardData(text: text)),
    clearClipboard: () async {
      await Clipboard.setData(const ClipboardData(text: ''));
    },
  );
  // A pending clear belongs to what is in the clipboard now; when the app
  // goes away the timer goes with it.
  ref.onDispose(guard.clearNow);
  return guard;
});

/// Deletes everything the app stores on the device.
final dataWipeServiceProvider = Provider<DataWipeService>((ref) {
  return DataWipeService(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
  );
});

/// Remembers the home filter between app runs.
final filterStoreProvider = Provider<FilterStore>((ref) {
  return FilterStore(SharedPreferencesStore());
});

/// Row IDs the user starred as favorites.
final favoritesProvider = StreamProvider<Set<String>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.favorites)
      .watch()
      .map((rows) => rows.map((row) => row.rowId).toSet());
});

/// Models from the current snapshot after applying [filterProvider].
final filteredModelsProvider = Provider<List<FreeModel>>((ref) {
  final snapshot = ref.watch(catalogProvider).valueOrNull;
  if (snapshot == null) return const <FreeModel>[];
  final favorites =
      ref.watch(favoritesProvider).valueOrNull ?? const <String>{};
  return ref.watch(filterProvider).apply(snapshot.models, favorites: favorites);
});

/// Loads the raw HTML of a freellm model detail page.
typedef DetailHtmlLoader = Future<String> Function(String url);

/// Opens an external URL. Injectable so widget tests never launch a browser.
typedef ExternalUrlLauncher = Future<bool> Function(Uri url);

/// Default [DetailHtmlLoader] backed by the shared HTTP client.
final detailHtmlLoaderProvider = Provider<DetailHtmlLoader>((ref) {
  final client = ref.watch(httpClientProvider);
  return (url) async {
    final response = await client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load $url (${response.statusCode})');
    }
    return response.body;
  };
});

/// Default [ExternalUrlLauncher] backed by `url_launcher`.
final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>((ref) {
  return (url) => launchUrl(url, mode: LaunchMode.externalApplication);
});

/// Bundled API details for every catalog model, keyed by detail path.
///
/// Generated by `tool/make_model_details.dart`. This lets the detail screen and
/// the test button work even when freellm.net is unreachable.
final modelDetailsAssetProvider = FutureProvider<Map<String, ModelDetail>>((
  ref,
) async {
  try {
    final body = await rootBundle.loadString('assets/model_details.json');
    final data = jsonDecode(body) as Map<String, dynamic>;
    final details = data['details'] as Map<String, dynamic>? ?? const {};
    return {
      for (final entry in details.entries)
        entry.key: ModelDetail(
          modelId: (entry.value as Map)['modelId'] as String,
          baseUrl: (entry.value as Map)['baseUrl'] as String,
          apiFormat: (entry.value as Map)['apiFormat'] as String? ?? '',
        ),
    };
  } catch (_) {
    return const <String, ModelDetail>{};
  }
});

/// Parsed API details for a freellm model detail page URL.
///
/// Resolution order: bundled asset → database cache → live fetch. The parsed
/// result is cached in the database, so the detail screen and the test button
/// keep working without re-fetching the page every time.
final modelDetailProvider = FutureProvider.family<ModelDetail, String>((
  ref,
  url,
) async {
  final path = Uri.tryParse(url)?.path ?? url;
  final bundled = await ref.watch(modelDetailsAssetProvider.future);
  final bundledDetail = bundled[path];
  if (bundledDetail != null) return bundledDetail;

  final db = ref.watch(databaseProvider);

  // The cache is best-effort: if the database is unavailable or slow the
  // detail is still fetched from the network.
  const cacheTimeout = Duration(milliseconds: 500);
  try {
    final cached = await db.getModelDetail(url).timeout(cacheTimeout);
    if (cached != null) {
      return ModelDetail(
        modelId: cached.modelId,
        baseUrl: cached.baseUrl,
        apiFormat: cached.apiFormat,
      );
    }
  } catch (_) {
    // Fall through to the network.
  }

  final loader = ref.watch(detailHtmlLoaderProvider);
  final html = await loader(url);
  final detail = ModelDetailSource.parse(html);
  try {
    await db.putModelDetail(url, detail).timeout(cacheTimeout);
  } catch (_) {
    // Caching is best-effort.
  }
  return detail;
});

/// Row IDs that appeared since the previous successful refresh.
final newModelIdsProvider = StreamProvider<Set<String>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.meta).watch().map((rows) {
    final row = rows.where((r) => r.key == 'new_model_ids').firstOrNull;
    if (row == null) return <String>{};
    final decoded = jsonDecode(row.value);
    return (decoded as List<dynamic>).cast<String>().toSet();
  });
});

/// Platform-backed secure storage used for provider API keys.
final secureStorageProvider = Provider<SecureStorageAdapter>((ref) {
  return FlutterSecureStorageAdapter();
});

/// Stores provider API keys in encrypted platform storage.
final keyStoreProvider = Provider<KeyStore>((ref) {
  return KeyStore(storage: ref.watch(secureStorageProvider));
});

/// Secure provider/key sync with the user's own server.
final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

/// The state holder of the home filter.
///
/// The filter is loaded from the store when the app starts, and every change
/// is written back. Writing happens behind the scenes: a filter that took two
/// taps to set must not cost a save button.
class FilterNotifier extends StateNotifier<ModelFilter> {
  FilterNotifier(this._store) : super(const ModelFilter()) {
    _load();
  }

  final FilterStore _store;

  Future<void> _load() async {
    final stored = await _store.load();
    if (stored.isEmpty) return;
    state = stored;
  }

  /// Replaces the filter with [filter] and remembers it.
  void update(ModelFilter filter) {
    state = filter;
    _store.save(filter);
  }

  /// Opens the full filter sheet with the defaults.
  void clear() => update(const ModelFilter());
}

/// Slugs of providers that currently have a saved API key.
final savedKeysProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(keyStoreProvider).savedProviderSlugs();
});

/// The number of API keys stored on the device.
///
/// The count is read when the home screen opens and dropped when it closes: a
/// number that survives a key change would be a wrong number.
final savedKeyCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final slugs = await ref.watch(keyStoreProvider).savedProviderSlugs();
  return slugs.length;
});

/// The number of models that answered in the last all-keys run.
///
/// The count is read once, like every other number of the home dashboard: a
/// Drift `watch` keeps a timer pending, and the dashboard only needs the
/// number at the moment it is shown.
final liveModelCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final db = ref.watch(databaseProvider);
  final rows = await db.select(db.liveModels).get();
  return rows.where((row) => row.ok).length;
});

/// The most recent probe of any model, or null when nothing was tested yet.
final lastProbeProvider = FutureProvider.autoDispose<ProbeRow?>((ref) async {
  final db = ref.watch(databaseProvider);
  final rows =
      await (db.select(db.probes)
            ..orderBy([
              (t) =>
                  OrderingTerm(expression: t.probedAt, mode: OrderingMode.desc),
            ])
            ..limit(1))
          .get();
  return rows.isEmpty ? null : rows.first;
});

/// What changed in the catalog since the previous refresh.
///
/// The report is read once, like every other number of the home dashboard, so
/// it is refreshed when the user pulls the catalog.
final catalogDiffProvider = FutureProvider.autoDispose<CatalogDiff>((
  ref,
) async {
  return ref.watch(catalogRepositoryProvider).catalogDiff();
});

/// The usage rows the statistics are built from, newest first.
///
/// A month of rows is enough for the day and month views, and it keeps the
/// read bounded when the table grows.
final usageSamplesProvider = FutureProvider.autoDispose<List<UsageSample>>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  final rows = await db.recentUsageSamples(limit: 1000);
  return usageSamplesOfRows(rows);
});

/// Resolves hostnames through DNS-over-HTTPS when enabled.
///
/// A custom endpoint from settings is tried first, then the built-in IP-based
/// endpoints.
final dohResolverProvider = Provider<DohResolver>((ref) {
  final custom = ref.watch(customDohProvider);
  final endpoints = <String>[
    if (custom != null && custom.isNotEmpty) custom,
    ...DohResolver.defaultEndpoints,
  ];
  final resolver = DohResolver(endpoints: endpoints);
  ref.onDispose(resolver.close);
  return resolver;
});

/// Shared HTTP client used by the probe engine.
///
/// When an HTTP proxy is configured, every request is routed through it.
/// Otherwise, when DoH is enabled, hostnames are resolved through Cloudflare's
/// DNS-over-HTTPS endpoint so a filtered system DNS cannot block the app.
final dioProvider = Provider<Dio>((ref) {
  final proxy = ref.watch(proxyProvider);
  final dohEnabled = ref.watch(dohProvider);
  final dio = Dio();

  if (proxy != null && proxy.isNotEmpty) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.findProxy = (uri) => 'PROXY $proxy';
        return client;
      },
    );
  } else if (dohEnabled) {
    final resolver = ref.watch(dohResolverProvider);
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.connectionFactory = (uri, proxyHost, proxyPort) async {
          final ip = await resolver.resolve(uri.host);
          final host = ip ?? uri.host;
          final socket = await Socket.connect(
            host,
            uri.port,
            timeout: const Duration(seconds: 10),
          );
          if (uri.scheme != 'https') {
            return ConnectionTask.fromSocket(
              Future<Socket>.value(socket),
              socket.destroy,
            );
          }
          // A raw socket returned from a connection factory is used as-is by
          // HttpClient: it does not upgrade it for https. The handshake must be
          // done here, with the original hostname so SNI and certificate
          // validation stay correct while the TCP connection goes to the
          // DoH-resolved IP.
          try {
            final secure = await SecureSocket.secure(socket, host: uri.host);
            return ConnectionTask.fromSocket(
              Future<Socket>.value(secure),
              socket.destroy,
            );
          } catch (_) {
            socket.destroy();
            rethrow;
          }
        };
        return client;
      },
    );
  }

  ref.onDispose(() => dio.close());
  return dio;
});

/// Runs availability probes and records their history.
final probeServiceProvider = Provider<ProbeRunner>((ref) {
  return ProbeService(
    dio: ref.watch(dioProvider),
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
    minRedactionLength: ref.watch(redactionSettingsProvider),
  );
});

/// Probes a sample of a provider's models in one batch.
final providerProbeServiceProvider = Provider<ProviderProbeRunner>((ref) {
  return ProviderProbeService(
    probeRunner: ref.watch(probeServiceProvider),
    detailLoader: ref.watch(detailHtmlLoaderProvider),
    bundledDetails: () => ref.read(modelDetailsAssetProvider.future),
  );
});

/// Latest probe per model rowId, keyed by rowId.
final latestProbesProvider = StreamProvider<Map<String, ProbeRow>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.probes).watch().map((rows) {
    final latest = <String, ProbeRow>{};
    for (final row in rows) {
      final existing = latest[row.rowId];
      if (existing == null || row.probedAt.isAfter(existing.probedAt)) {
        latest[row.rowId] = row;
      }
    }
    return latest;
  });
});

/// Discovers the models a provider key can access.
final modelDiscoveryServiceProvider = Provider<ModelDiscoveryService>((ref) {
  return ModelDiscoveryService(dio: ref.watch(dioProvider));
});

/// Probes a single discovered model with minimal tokens.
final modelProbeProvider = Provider<ModelProbe>((ref) {
  return ModelProbe(dio: ref.watch(dioProvider));
});

/// Tests every saved key and discovers all live models.
final allKeysProbeServiceProvider = Provider<AllKeysProbeService>((ref) {
  return AllKeysProbeService(
    discovery: ref.watch(modelDiscoveryServiceProvider),
    probe: ref.watch(modelProbeProvider),
    keys: ref.watch(keyStoreProvider),
  );
});

/// Checks whether a base URL points at a working model endpoint.
final connectionCheckServiceProvider = Provider<ConnectionChecker>((ref) {
  return ConnectionCheckService(dio: ref.watch(dioProvider));
});

/// Tests the capabilities of a model with minimal requests.
final capabilityProbeProvider = Provider<CapabilityProbe>((ref) {
  return CapabilityProbe(dio: ref.watch(dioProvider));
});

/// Runs the capability matrix of a model and stores the results.
final capabilityServiceProvider = Provider<CapabilityRunner>((ref) {
  return CapabilityService(
    probe: ref.watch(capabilityProbeProvider),
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
  );
});

/// The stored capability results of a model, keyed by capability.
///
/// The results are read once per model: they only change when the user runs
/// the matrix again, and the section that runs it keeps the fresh values.
final capabilityResultsProvider =
    FutureProvider.family<Map<Capability, CapabilityResult>, String>((
      ref,
      rowId,
    ) async {
      final db = ref.watch(databaseProvider);
      final rows = await db.capabilityResultsFor(rowId);
      final results = <Capability, CapabilityResult>{};
      for (final row in rows) {
        final capability = Capability.tryParse(row.capability);
        if (capability == null) continue;
        results[capability] = CapabilityResult(
          capability: capability,
          ok: row.ok,
          detail: row.detail,
        );
      }
      return results;
    });

/// Probes the models of a user-defined provider.
final customProviderProbeServiceProvider = Provider<CustomProviderProbeRunner>((
  ref,
) {
  return CustomProviderProbeService(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
    discovery: ref.watch(modelDiscoveryServiceProvider),
    probe: ref.watch(modelProbeProvider),
    minRedactionLength: ref.watch(redactionSettingsProvider),
  );
});

/// Stored live-model results, newest run only.
final liveModelsProvider = StreamProvider<List<LiveModelRow>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.liveModels).watch();
});

/// User base-URL overrides, keyed by provider slug.
final providerOverridesProvider = StreamProvider<Map<String, String>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.providerOverrides)
      .watch()
      .map((rows) => {for (final row in rows) row.slug: row.baseUrl});
});

/// The user's custom providers.
final customProvidersProvider = StreamProvider<List<ProviderInfo>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.customProviders)
      .watch()
      .map(
        (rows) => rows.map(CustomProviderRepository.providerFromRow).toList(),
      );
});

/// Stores, loads and deletes the user's custom providers.
final customProviderRepositoryProvider = Provider<CustomProviderRepository>((
  ref,
) {
  return CustomProviderRepository(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
  );
});

/// Catalog providers plus the user's custom providers, with URL overrides
/// applied.
final effectiveProvidersProvider = Provider<List<ProviderInfo>>((ref) {
  final catalog =
      ref.watch(catalogProvider).valueOrNull?.providers ??
      const <ProviderInfo>[];
  final custom =
      ref.watch(customProvidersProvider).valueOrNull ?? const <ProviderInfo>[];
  final overrides =
      ref.watch(providerOverridesProvider).valueOrNull ??
      const <String, String>{};
  return mergeProviders(catalog: catalog, custom: custom, overrides: overrides);
});

/// Exports and imports the probe history, the custom providers and the keys.
///
/// A backup never carries an API key; the keys are exported on their own.
final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
    minRedactionLength: ref.watch(redactionSettingsProvider),
    ensureCatalogueReady: () async {
      // The catalogue decides which providers the app can show, so a key of
      // a provider that only the live catalogue knows must not be dropped.
      // The wait is bounded: a slow network must not block the import, and
      // the refresh keeps running in the background.
      try {
        await ref
            .read(catalogRefreshProvider.future)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // The import continues with the catalogue the app already has.
      }
    },
  );
});

/// Scrubs credentials out of the probe history.
///
/// The app redacts a probe result before it stores it, but the versions
/// before v0.6.2 kept the raw response body of a failed probe. The scrub
/// runs once in the background at start-up.
final historySanitizerProvider = FutureProvider<int>((ref) async {
  return HistorySanitizer(
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
    minLength: ref.watch(redactionSettingsProvider),
  ).sanitize();
});

/// Latest GitHub release compared with the installed version.
final updateInfoProvider = FutureProvider<UpdateInfo?>((ref) async {
  return checkForUpdate(
    currentVersion: appVersion,
    client: ref.watch(httpClientProvider),
  );
});

/// Live-test history points, read once per screen visit.
///
/// A Drift `watch` keeps a timer pending (the dashboard learned this the
/// hard way), and stability numbers only change when a test run finishes,
/// so a one-shot read refreshed on revisit is enough.
final liveProbeHistoryProvider = FutureProvider.autoDispose<List<HistoryPoint>>(
  (ref) async {
    final db = ref.watch(databaseProvider);
    final rows = await db.liveProbeHistorySince(
      DateTime.now().subtract(const Duration(days: 30)),
    );
    return [
      for (final row in rows)
        HistoryPoint(
          providerSlug: row.providerSlug,
          modelId: row.modelId,
          ok: row.ok,
          latencyMs: row.latencyMs,
          errorKind: row.errorKind,
          probedAt: row.probedAt,
        ),
    ];
  },
);

/// Per-model stability over the last 7 days, keyed `slug:modelId`.
final modelStabilityProvider = Provider<Map<String, StabilityStats>>((ref) {
  final points = ref.watch(liveProbeHistoryProvider).valueOrNull ?? const [];
  return stabilityByModel(points, now: DateTime.now());
});

/// Models that used to answer and whose latest probe failed.
final modelDeathNoticesProvider = Provider<List<ModelDeathNotice>>((ref) {
  final points = ref.watch(liveProbeHistoryProvider).valueOrNull ?? const [];
  return modelDeathNotices(points, now: DateTime.now());
});

/// Persian quality scores, keyed `slug:modelId`, read once per visit.
final qualityScoresProvider =
    FutureProvider.autoDispose<Map<String, QualityScoreRow>>((ref) async {
      final db = ref.watch(databaseProvider);
      final rows = await db.select(db.qualityScores).get();
      return {
        for (final row in rows) '${row.providerSlug}:${row.modelId}': row,
      };
    });

/// Stored live snapshot, read once per visit (see history provider note).
final liveSnapshotProvider = FutureProvider.autoDispose<List<LiveModelRow>>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  return db.select(db.liveModels).get();
});

/// «بهترین مدل الان» from the stored live snapshot, stability and quality.
///
/// Provider names come from the catalogue snapshot the home screen already
/// watches; subscribing to the live/custom-provider streams here would
/// keep Drift timers alive on the home screen.
final bestModelNowProvider = Provider<BestModelCandidate?>((ref) {
  final live = ref.watch(liveSnapshotProvider).valueOrNull ?? const [];
  final catalog = ref.watch(catalogProvider).valueOrNull;
  final names = {
    for (final p in catalog?.providers ?? const <ProviderInfo>[])
      p.slug: p.name,
  };
  final stability = ref.watch(modelStabilityProvider);
  final quality = ref.watch(qualityScoresProvider).valueOrNull ?? const {};
  final candidates = <BestModelCandidate>[];
  for (final row in live) {
    if (!row.ok) continue;
    final key = '${row.providerSlug}:${row.modelId}';
    final stats = stability[key];
    candidates.add(
      BestModelCandidate(
        providerSlug: row.providerSlug,
        providerName: names[row.providerSlug] ?? row.providerSlug,
        modelId: row.modelId,
        latencyMs: row.latencyMs,
        codingRank: row.codingRank,
        stability: stats?.stability,
        avgLatencyMs: stats?.avgLatencyMs,
        qualityScore: quality[key]?.score,
      ),
    );
  }
  return bestModelNow(candidates);
});
