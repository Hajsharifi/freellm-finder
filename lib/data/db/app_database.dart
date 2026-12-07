import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';

part 'app_database.g.dart';

/// Cached provider catalog entries from `status.json`.
class Providers extends Table {
  TextColumn get slug => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text().nullable()();
  TextColumn get apiKeyUrl => text().nullable()();
  TextColumn get status => text()();
  IntColumn get freeModelsCount => integer()();
  TextColumn get verifiedProtocols => text()();

  @override
  Set<Column> get primaryKey => {slug};
}

/// Cached free model rows from the freellm.net models table.
@DataClassName('ModelRow')
class Models extends Table {
  TextColumn get rowId => text()();
  TextColumn get providerSlug => text()();
  TextColumn get providerName => text()();
  TextColumn get displayName => text()();
  TextColumn get detailPath => text()();
  IntColumn get score => integer().nullable()();
  IntColumn get contextTokens => integer().nullable()();
  TextColumn get modalities => text()();
  TextColumn get rateLimitText => text().nullable()();
  BoolColumn get noCreditCard => boolean()();
  BoolColumn get verified => boolean()();
  BoolColumn get free => boolean()();
  DateTimeColumn get releasedAt => dateTime().nullable()();
  TextColumn get statusText => text()();

  @override
  Set<Column> get primaryKey => {rowId};
}

/// History of availability probes for individual model rows.
@DataClassName('ProbeRow')
class Probes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get rowId => text()();
  BoolColumn get ok => boolean()();
  TextColumn get message => text()();
  IntColumn get latencyMs => integer()();
  DateTimeColumn get probedAt => dateTime()();

  /// Which probe stage produced the result, e.g. `request` or `response`.
  TextColumn get stage => text().nullable()();

  /// Redacted technical detail (response snippet or exception type).
  TextColumn get technicalDetail => text().nullable()();
}

/// Small key/value store for catalog metadata such as `sourceUpdatedAt`.
@DataClassName('MetaRow')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// User overrides for a provider's base URL.
@DataClassName('ProviderOverrideRow')
class ProviderOverrides extends Table {
  TextColumn get slug => text()();
  TextColumn get baseUrl => text()();

  @override
  Set<Column> get primaryKey => {slug};
}

/// Models discovered live from a provider's `/models` endpoint.
@DataClassName('LiveModelRow')
class LiveModels extends Table {
  TextColumn get providerSlug => text()();
  TextColumn get modelId => text()();
  BoolColumn get ok => boolean()();
  IntColumn get latencyMs => integer()();
  DateTimeColumn get probedAt => dateTime()();
  IntColumn get codingRank => integer()();
  TextColumn get rankSource => text()();

  @override
  Set<Column> get primaryKey => {providerSlug, modelId};
}

/// Models the user starred as favorites.
@DataClassName('FavoriteRow')
class Favorites extends Table {
  TextColumn get rowId => text()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {rowId};
}

/// Cached API details parsed from a freellm.net model detail page.
@DataClassName('ModelDetailRow')
class ModelDetails extends Table {
  TextColumn get detailUrl => text()();
  TextColumn get modelId => text()();
  TextColumn get baseUrl => text()();
  TextColumn get apiFormat => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {detailUrl};
}

/// User-defined providers that are not part of the bundled catalog.
@DataClassName('CustomProviderRow')
class CustomProviders extends Table {
  TextColumn get slug => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text()();
  TextColumn get apiFormat => text()();
  TextColumn get modelIds => text()();
  TextColumn get authHeader => text().nullable()();
  BoolColumn get requiresKey => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {slug};
}

/// The result of a capability test for one model.
///
/// The primary key is the pair, so a model has one row per capability and a
/// new run replaces the old row instead of piling up.
@DataClassName('CapabilityResultRow')
class CapabilityResults extends Table {
  TextColumn get rowId => text()();
  TextColumn get capability => text()();
  BoolColumn get ok => boolean()();
  DateTimeColumn get probedAt => dateTime()();

  /// A short Persian reason, set when the capability is missing.
  TextColumn get detail => text().nullable()();

  @override
  Set<Column> get primaryKey => {rowId, capability};
}

@DriftDatabase(
  tables: [
    Providers,
    Models,
    Probes,
    Meta,
    ModelDetails,
    Favorites,
    LiveModels,
    ProviderOverrides,
    CustomProviders,
    CapabilityResults,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device SQLite database in the application documents folder.
  factory AppDatabase.open() => AppDatabase(_openConnection());

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(probes, probes.stage);
            await m.addColumn(probes, probes.technicalDetail);
          }
          if (from < 3) {
            await m.createTable(modelDetails);
          }
          if (from < 4) {
            await m.createTable(favorites);
          }
          if (from < 5) {
            await m.createTable(liveModels);
          }
          if (from < 6) {
            await m.createTable(providerOverrides);
          }
          if (from < 7) {
            await m.createTable(customProviders);
          }
          if (from < 8) {
            await m.createTable(capabilityResults);
          }
        },
      );

  /// Sets or clears the base URL override for [slug].
  Future<void> setProviderBaseUrl(String slug, String? baseUrl) async {
    if (baseUrl == null || baseUrl.trim().isEmpty) {
      await (delete(providerOverrides)
            ..where((table) => table.slug.equals(slug)))
          .go();
    } else {
      await into(providerOverrides).insertOnConflictUpdate(
        ProviderOverridesCompanion.insert(
          slug: slug,
          baseUrl: baseUrl.trim(),
        ),
      );
    }
  }

  /// Replaces the stored live-model results with [rows].
  ///
  /// The rows are written as an upsert: a duplicate provider/model pair must
  /// not abort the whole replacement and lose the previous snapshot.
  Future<void> replaceLiveModels(Iterable<LiveModelsCompanion> rows) async {
    await transaction(() async {
      await delete(liveModels).go();
      await batch(
        (batch) => batch.insertAllOnConflictUpdate(liveModels, rows.toList()),
      );
    });
  }

  /// Adds [rowId] to the favorites, or removes it when already present.
  Future<void> toggleFavorite(String rowId) async {
    final existing = await (select(favorites)
          ..where((table) => table.rowId.equals(rowId)))
        .getSingleOrNull();
    if (existing == null) {
      await into(favorites).insert(
        FavoritesCompanion.insert(rowId: rowId, addedAt: DateTime.now()),
      );
    } else {
      await (delete(favorites)..where((table) => table.rowId.equals(rowId)))
          .go();
    }
  }

  /// Returns the cached detail for [detailUrl], or `null` when not cached.
  Future<ModelDetailRow?> getModelDetail(String detailUrl) =>
      (select(modelDetails)..where((t) => t.detailUrl.equals(detailUrl)))
          .getSingleOrNull();

  /// Inserts or replaces the cached detail for [detailUrl].
  Future<void> putModelDetail(String detailUrl, ModelDetail detail) =>
      into(modelDetails).insertOnConflictUpdate(
        ModelDetailsCompanion.insert(
          detailUrl: detailUrl,
          modelId: detail.modelId,
          baseUrl: detail.baseUrl,
          apiFormat: detail.apiFormat,
          fetchedAt: DateTime.now(),
        ),
      );

  /// The stored capability results of [rowId].
  Future<List<CapabilityResultRow>> capabilityResultsFor(String rowId) =>
      (select(capabilityResults)..where((table) => table.rowId.equals(rowId)))
          .get();

  /// Replaces the stored capability results of [rowId] with [results].
  ///
  /// The rows of the model are deleted first, so a capability that is not in
  /// the new run does not keep a stale result from an older one.
  Future<void> replaceCapabilityResults(
    String rowId,
    List<CapabilityResult> results,
  ) async {
    if (results.isEmpty) return;
    final probedAt = DateTime.now();
    await transaction(() async {
      await (delete(capabilityResults)
            ..where((table) => table.rowId.equals(rowId)))
          .go();
      await batch((batch) {
        batch.insertAll(
          capabilityResults,
          results
              .map(
                (result) => CapabilityResultsCompanion.insert(
                  rowId: rowId,
                  capability: result.capability.name,
                  ok: result.ok,
                  probedAt: probedAt,
                  detail: Value(result.detail),
                ),
              )
              .toList(),
        );
      });
    });
  }
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'freellm_finder.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
