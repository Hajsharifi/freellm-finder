import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart' hide Provider;
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_service.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';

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

/// Current home-screen filter state.
final filterProvider = StateProvider<ModelFilter>((ref) {
  return const ModelFilter();
});

/// Models from the current snapshot after applying [filterProvider].
final filteredModelsProvider = Provider<List<FreeModel>>((ref) {
  final snapshot = ref.watch(catalogProvider).valueOrNull;
  if (snapshot == null) return const <FreeModel>[];
  return ref.watch(filterProvider).apply(snapshot.models);
});

/// Loads the raw HTML of a freellm model detail page.
typedef DetailHtmlLoader = Future<String> Function(String url);

/// Opens an external URL. Injectable so widget tests never launch a browser.
typedef ExternalUrlLauncher = Future<bool> Function(Uri url);

/// Default [DetailHtmlLoader] backed by the shared HTTP client.
final detailHtmlLoaderProvider = Provider<DetailHtmlLoader>((ref) {
  final client = ref.watch(httpClientProvider);
  return (url) async {
    final response =
        await client.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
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

/// Parsed API details for a freellm model detail page URL.
final modelDetailProvider =
    FutureProvider.family<ModelDetail, String>((ref, url) async {
  final loader = ref.watch(detailHtmlLoaderProvider);
  final html = await loader(url);
  return ModelDetailSource.parse(html);
});

/// Platform-backed secure storage used for provider API keys.
final secureStorageProvider = Provider<SecureStorageAdapter>((ref) {
  return FlutterSecureStorageAdapter();
});

/// Stores provider API keys in encrypted platform storage.
final keyStoreProvider = Provider<KeyStore>((ref) {
  return KeyStore(storage: ref.watch(secureStorageProvider));
});

/// Slugs of providers that currently have a saved API key.
final savedKeysProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(keyStoreProvider).savedProviderSlugs();
});

/// Shared HTTP client used by the probe engine.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio();
  ref.onDispose(() => dio.close());
  return dio;
});

/// Runs availability probes and records their history.
final probeServiceProvider = Provider<ProbeRunner>((ref) {
  return ProbeService(
    dio: ref.watch(dioProvider),
    db: ref.watch(databaseProvider),
    keys: ref.watch(keyStoreProvider),
  );
});

/// Probes a sample of a provider's models in one batch.
final providerProbeServiceProvider = Provider<ProviderProbeRunner>((ref) {
  return ProviderProbeService(
    probeRunner: ref.watch(probeServiceProvider),
    detailLoader: ref.watch(detailHtmlLoaderProvider),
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
