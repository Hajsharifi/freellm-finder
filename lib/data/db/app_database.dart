import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/probe/probe_usage.dart';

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

  /// Which position in the run this model was probed at, or `null`.
  ///
  /// The all-keys run probes one model at a time and stops on the first answer
  /// when the user asked for an auto-pick. Storing the order makes the pick
  /// survive the restart: the number the user saw on the live screen is the
  /// number the next run is compared against.
  IntColumn get pickOrder => integer().nullable()();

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

/// One recorded probe request: which provider answered, when, and the tokens it
/// counted.
///
/// The row deliberately carries no key, no URL and no response body. Only the
/// numbers the provider reported are kept, so a leaked database cannot leak a
/// credential and the usage page can be built from the database alone.
@DataClassName('UsageSampleRow')
class UsageSamples extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The provider slug that answered the request.
  TextColumn get providerSlug => text()();

  /// When the request was made.
  DateTimeColumn get probedAt => dateTime()();

  /// Tokens the provider charged for the request.
  IntColumn get promptTokens => integer()();

  /// Tokens the provider generated for the request.
  IntColumn get completionTokens => integer()();

  /// The provider-reported total.
  IntColumn get totalTokens => integer()();
}


/// History of live-test outcomes per provider/model (all-keys and
/// single-provider runs). Unlike [LiveModels], which keeps only the newest
/// snapshot, every run appends rows here so stability and average latency
/// over recent days can be computed, and a model that used to answer and now
/// fails can be noticed. Rows older than 30 days are pruned on insert.
@DataClassName('LiveProbeHistoryRow')
class LiveProbeHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get providerSlug => text()();
  TextColumn get modelId => text()();
  BoolColumn get ok => boolean()();
  IntColumn get latencyMs => integer()();

  /// Error class of a failed probe: an HTTP status (`http-429`) or a typed
  /// transport kind (`timeout`, `network`). Null when the model answered.
  TextColumn get errorKind => text().nullable()();
  DateTimeColumn get probedAt => dateTime()();
}

/// Persian quality score of one model, from the in-app quality eval.
/// One row per provider/model; a new eval replaces the old score.
@DataClassName('QualityScoreRow')
class QualityScores extends Table {
  TextColumn get providerSlug => text()();
  TextColumn get modelId => text()();

  /// Mean score over the eval tests, 0..1.
  RealColumn get score => real()();
  IntColumn get testsPassed => integer()();
  IntColumn get testsTotal => integer()();

  /// Provider of the judge model, always different from [providerSlug]
  /// when a judge was available; null for local-checks-only scoring.
  TextColumn get judgeProviderSlug => text().nullable()();
  DateTimeColumn get evaluatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {providerSlug, modelId};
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
    UsageSamples,
    LiveProbeHistory,
    QualityScores,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device SQLite database in the application documents folder.
  factory AppDatabase.open() => AppDatabase(_openConnection());

  @override
  int get schemaVersion => 10;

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
          if (from < 10) {
            await m.createTable(liveProbeHistory);
            await m.createTable(qualityScores);
          }
          if (from < 9) {
            await m.createTable(usageSamples);
            await m.addColumn(
                liveModels, liveModels.pickOrder as GeneratedColumn<Object>);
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

  /// Replaces the stored live-model results of one provider only.
  ///
  /// The single-provider test must not wipe the results the other keys
  /// earned in earlier runs, so only rows of [providerSlug] are deleted.
  Future<void> replaceLiveModelsForProvider(
    String providerSlug,
    Iterable<LiveModelsCompanion> rows,
  ) async {
    await transaction(() async {
      await (delete(liveModels)
            ..where((table) => table.providerSlug.equals(providerSlug)))
          .go();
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

  /// Records one probe request and the tokens it cost.
  ///
  /// A provider that reports no usable usage block writes no row at all: a row
  /// of zeros would read as "the model used nothing", which is a different
  /// claim from "the provider did not say".
  Future<void> recordUsageSample({
    required String providerSlug,
    required DateTime probedAt,
    ProbeUsage? usage,
  }) async {
    final slug = providerSlug.trim();
    if (slug.isEmpty) return;
    if (usage == null || !usage.hasTokens) return;

    await into(usageSamples).insert(
      UsageSamplesCompanion.insert(
        providerSlug: slug,
        probedAt: probedAt,
        promptTokens: usage.promptTokens,
        completionTokens: usage.completionTokens,
        totalTokens: usage.totalTokens,
      ),
    );
  }

  /// The most recent usage rows, newest first.
  ///
  /// [limit] caps how many rows are read: the usage page needs a month, not the
  /// whole table. [since] keeps the rows recorded on or after that moment.
  Future<List<UsageSampleRow>> recentUsageSamples({
    int limit = 500,
    DateTime? since,
  }) {
    final query = select(usageSamples)
      ..orderBy([
        (table) => OrderingTerm(
              expression: table.probedAt,
              mode: OrderingMode.desc,
            ),
      ])
      ..limit(limit);
    if (since != null) {
      query.where((table) => table.probedAt.isBiggerOrEqualValue(since));
    }
    return query.get();
  }

  /// Removes every usage row, as part of "delete all data".
  Future<void> clearUsageSamples() => delete(usageSamples).go();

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
  /// Appends one live-test run to the history and prunes old rows.
  ///
  /// History is bounded two ways: rows older than 30 days go, and the table
  /// keeps at most the newest 6000 rows, so years of daily all-keys runs
  /// cannot grow the database without limit.
  Future<void> recordLiveProbeHistory(
    Iterable<LiveProbeHistoryCompanion> rows,
  ) async {
    final list = rows.toList();
    if (list.isEmpty) return;
    await transaction(() async {
      await batch((batch) => batch.insertAll(liveProbeHistory, list));
      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      await (delete(liveProbeHistory)
            ..where((t) => t.probedAt.isSmallerThanValue(cutoff)))
          .go();
      await customStatement(
        'DELETE FROM live_probe_history WHERE id NOT IN '
        '(SELECT id FROM live_probe_history ORDER BY id DESC LIMIT 6000)',
      );
    });
  }

  /// Live-test history since [since], newest first.
  Future<List<LiveProbeHistoryRow>> liveProbeHistorySince(DateTime since) {
    return (select(liveProbeHistory)
          ..where((t) => t.probedAt.isBiggerOrEqualValue(since))
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.probedAt,
                  mode: OrderingMode.desc,
                ),
          ]))
        .get();
  }

  /// Stores (or replaces) the Persian quality score of one model.
  Future<void> putQualityScore(QualityScoresCompanion row) =>
      into(qualityScores).insertOnConflictUpdate(row);
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'freellm_finder.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
