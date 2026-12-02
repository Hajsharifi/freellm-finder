import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart' hide Provider;
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/home/model_filter.dart';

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
