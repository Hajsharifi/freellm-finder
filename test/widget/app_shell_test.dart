import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/provider_health.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/features/home/home_dashboard.dart';
import 'package:freellm_finder/features/history/history_screen.dart';
import 'package:freellm_finder/features/history/probe_history.dart';
import 'package:freellm_finder/features/keys/keys_screen.dart';
import 'package:freellm_finder/features/live/live_models_screen.dart';
import 'package:freellm_finder/features/providers/providers_screen.dart';
import 'package:freellm_finder/features/settings/settings_screen.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

import '../support/sqlite_test_config.dart';

/// An [AllKeysProbeService] that records the runs it was asked for.
class _FakeAllKeys implements AllKeysProbeService {
  @override
  int get providerConcurrency => 6;

  @override
  Duration get modelGap => Duration.zero;

  @override
  Duration get rateLimitRetryWait => Duration.zero;

  int runCount = 0;
  List<ProviderInfo> lastProviders = const [];

  @override
  Future<AllKeysResult> run({
    required List<ProviderInfo> providers,
    required List<FreeModel> catalog,
    void Function(AllKeysProgress progress)? onProgress,
    void Function(AllKeysResult partial)? onPartialResult,
    bool Function()? isCancelled,
    String? onlyProviderSlug,
    void Function(LiveModelResult model)? onModelResult,
  }) async {
    runCount++;
    lastProviders = providers;
    return const AllKeysResult(
      providers: <ProviderDiscoveryResult>[],
      liveModels: <LiveModelResult>[],
    );
  }
}

/// A secure storage that keeps the keys in memory.
class _FakeStorage implements SecureStorageAdapter {
  _FakeStorage(this.keys);

  final Map<String, String> keys;

  @override
  Future<void> write(String key, String value) async {
    keys[key] = value;
  }

  @override
  Future<String?> read(String key) async => keys[key];

  @override
  Future<void> delete(String key) async {
    keys.remove(key);
  }

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(keys);
}

const _openRouter = ProviderInfo(
  slug: 'openrouter',
  name: 'OpenRouter',
  status: 'Operational',
  freeModelsCount: 1,
  verifiedProtocols: <String>['OpenAI Chat Completions'],
);

CatalogSnapshot _snapshot({bool isStale = false}) {
  return CatalogSnapshot(
    providers: const [_openRouter],
    models: const <FreeModel>[],
    sourceUpdatedAt: DateTime.utc(2026, 12, 1, 10, 30),
    isStale: isStale,
    staleReason: isStale ? 'network unavailable' : null,
  );
}

ProbeRow _probe({
  required String rowId,
  required bool ok,
  required DateTime probedAt,
}) {
  return ProbeRow(
    id: 1,
    rowId: rowId,
    ok: ok,
    message: ok ? StringsFa.probeSuccess : StringsFa.probeInvalidKey,
    latencyMs: 120,
    probedAt: probedAt,
  );
}

LiveModelRow _liveRow({
  required String providerSlug,
  required String modelId,
  bool ok = true,
}) {
  return LiveModelRow(
    providerSlug: providerSlug,
    modelId: modelId,
    ok: ok,
    latencyMs: 120,
    probedAt: DateTime.utc(2026, 12, 3),
    codingRank: 72,
    rankSource: 'family',
  );
}

/// Builds the app around an in-memory database that holds the given rows.
Future<Widget> _app({
  _FakeAllKeys? service,
  List<String> savedKeys = const ['openrouter'],
  List<ProbeRow> probes = const [],
  List<LiveModelRow> liveModels = const [],
  CatalogSnapshot? snapshot,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);

  for (final probe in probes) {
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: probe.rowId,
            ok: probe.ok,
            message: probe.message,
            latencyMs: probe.latencyMs,
            probedAt: probe.probedAt,
          ),
        );
  }
  for (final row in liveModels) {
    await db.into(db.liveModels).insert(
          LiveModelsCompanion.insert(
            providerSlug: row.providerSlug,
            modelId: row.modelId,
            ok: row.ok,
            latencyMs: row.latencyMs,
            probedAt: row.probedAt,
            codingRank: row.codingRank,
            rankSource: row.rankSource,
          ),
        );
  }

  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider
          .overrideWith((ref) => Stream.value(snapshot ?? _snapshot())),
      keyStoreProvider.overrideWithValue(
        KeyStore(
          storage: _FakeStorage({
            for (final slug in savedKeys) 'api_key_$slug': 'secret-$slug',
          }),
        ),
      ),
      liveModelsProvider.overrideWith((ref) => Stream.value(const [])),
      probeHistoryProvider.overrideWith(
        (ref) => Stream.value(const <ProbeHistoryEntry>[]),
      ),
      newModelIdsProvider.overrideWith((ref) => Stream.value(const <String>{})),
      favoritesProvider.overrideWith((ref) => Stream.value(const <String>{})),
      updateInfoProvider.overrideWith((ref) async => null),
      providerHealthProvider
          .overrideWith((ref) async => ProviderHealthSnapshot.empty),
      customProvidersProvider.overrideWith((ref) => Stream.value(const [])),
      providerOverridesProvider.overrideWith(
        (ref) => Stream.value(const <String, String>{}),
      ),
      effectiveProvidersProvider.overrideWithValue(const [_openRouter]),
      allKeysProbeServiceProvider.overrideWithValue(service ?? _FakeAllKeys()),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
    ],
    child: const FreeLlmFinderApp(),
  );
}

/// Pumps the app and waits until every provider has delivered its value.
Future<void> _pump(
  WidgetTester tester, {
  _FakeAllKeys? service,
  List<String> savedKeys = const ['openrouter'],
  List<ProbeRow> probes = const [],
  List<LiveModelRow> liveModels = const [],
  CatalogSnapshot? snapshot,
}) async {
  await tester.pumpWidget(
    await _app(
      service: service,
      savedKeys: savedKeys,
      probes: probes,
      liveModels: liveModels,
      snapshot: snapshot,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('the shell shows the four bottom destinations', (tester) async {
    await _pump(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text(StringsFa.home), findsOneWidget);
    expect(find.text(StringsFa.liveShort), findsOneWidget);
    expect(find.text(StringsFa.keysShort), findsOneWidget);
    expect(find.text(StringsFa.more), findsOneWidget);
  });

  testWidgets('the live destination opens the live models screen',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.liveShort));
    await tester.pumpAndSettle();

    expect(find.byType(LiveModelsScreen), findsOneWidget);
    expect(find.text(StringsFa.liveModels), findsOneWidget);
  });

  testWidgets('the keys destination opens the keys screen', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.keysShort));
    await tester.pumpAndSettle();

    expect(find.byType(KeysScreen), findsOneWidget);
    expect(find.text(StringsFa.apiKeys), findsOneWidget);
  });

  testWidgets('the home destination returns to the catalogue', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.liveShort));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.home));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.appName), findsOneWidget);
    expect(find.byType(LiveModelsScreen), findsNothing);
  });

  testWidgets('the more destination lists the secondary screens',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.providers), findsOneWidget);
    expect(find.text(StringsFa.history), findsOneWidget);
    expect(find.text(StringsFa.settings), findsOneWidget);
  });

  testWidgets('the more menu opens the providers screen', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.providers));
    await tester.pumpAndSettle();

    expect(find.byType(ProvidersScreen), findsOneWidget);
  });

  testWidgets('the more menu opens the history screen', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.history));
    await tester.pumpAndSettle();

    expect(find.byType(HistoryScreen), findsOneWidget);
  });

  testWidgets('the more menu opens the settings screen', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.settings));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('the dashboard counts the keys and the live models',
      (tester) async {
    await _pump(
      tester,
      savedKeys: const ['openrouter', 'gemini'],
      liveModels: [
        _liveRow(providerSlug: 'openrouter', modelId: 'llama-3'),
        _liveRow(providerSlug: 'openrouter', modelId: 'claude-3'),
        _liveRow(providerSlug: 'openrouter', modelId: 'broken', ok: false),
      ],
    );

    expect(
      find.descendant(
        of: find.byKey(dashboardKeysTileKey),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(dashboardLiveModelsTileKey),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the dashboard shows the latest probe', (tester) async {
    final older = DateTime(2026, 12, 4, 10, 0);
    final newer = DateTime(2026, 12, 5, 12, 30);
    await _pump(
      tester,
      probes: [
        _probe(
          rowId: '/models/openrouter/old',
          ok: true,
          probedAt: older,
        ),
        _probe(
          rowId: '/models/openrouter/new',
          ok: true,
          probedAt: newer,
        ),
      ],
    );

    expect(
      find.descendant(
        of: find.byKey(dashboardLastTestTileKey),
        matching: find.text(formatDateTime(newer)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the dashboard says when nothing was tested yet', (tester) async {
    await _pump(tester);

    expect(
      find.descendant(
        of: find.byKey(dashboardLastTestTileKey),
        matching: find.text(StringsFa.neverTested),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the dashboard warns about a stale catalogue', (tester) async {
    await _pump(tester, snapshot: _snapshot(isStale: true));

    expect(find.text(StringsFa.staleData), findsOneWidget);
    expect(find.text(StringsFa.catalogFresh), findsNothing);
  });

  testWidgets('the dashboard reports a fresh catalogue', (tester) async {
    await _pump(tester);

    expect(find.text(StringsFa.catalogFresh), findsOneWidget);
    expect(find.text(StringsFa.staleData), findsNothing);
  });

  testWidgets('the home button starts the all-keys run on the live screen',
      (tester) async {
    final service = _FakeAllKeys();
    await _pump(tester, service: service);

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    // The progress indicator animates forever, so pump a few frames instead
    // of waiting for the widget tree to settle.
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LiveModelsScreen), findsOneWidget);
    expect(service.runCount, 1);
    expect(
      service.lastProviders.map((provider) => provider.slug),
      contains('openrouter'),
    );
  });

  testWidgets('the live screen does not run on its own', (tester) async {
    final service = _FakeAllKeys();
    await _pump(tester, service: service);

    await tester.tap(find.text(StringsFa.liveShort));
    await tester.pumpAndSettle();

    expect(service.runCount, 0);
  });
}
