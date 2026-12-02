import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/features/home/home_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/update/update_checker.dart';
import 'package:freellm_finder/utils/formatters.dart';

import '../support/sqlite_test_config.dart';

const _longName =
    'A very long model name that should never overflow the model tile layout';

const _detailHtml = '''
<section class="api-details">
  <div class="api-details-grid">
    <div class="api-detail">
      <span>Base URL</span>
      <div class="api-detail-value"><code>https://example.com/v1</code></div>
    </div>
    <div class="api-detail">
      <span>Model ID</span>
      <div class="api-detail-value"><code>gemini-2-flash</code></div>
    </div>
    <div class="api-detail">
      <span>API format</span>
      <strong>OpenAI Chat Completions</strong>
    </div>
  </div>
</section>
''';

FreeModel _model({
  required String rowId,
  required String providerSlug,
  required String providerName,
  required String displayName,
  int? score,
  int? contextTokens,
  Set<String> modalities = const {'text'},
  bool noCreditCard = true,
  bool verified = false,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: providerSlug,
    providerName: providerName,
    displayName: displayName,
    detailPath: rowId,
    score: score,
    contextTokens: contextTokens,
    modalities: modalities,
    rateLimitText: null,
    noCreditCard: noCreditCard,
    verified: verified,
    free: true,
    releasedAt: null,
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot() {
  return CatalogSnapshot(
    providers: const [
      ProviderInfo(
        slug: 'gemini',
        name: 'Gemini',
        status: 'online',
        freeModelsCount: 1,
        verifiedProtocols: ['openai'],
      ),
      ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        status: 'online',
        freeModelsCount: 1,
        verifiedProtocols: ['openai'],
      ),
      ProviderInfo(
        slug: 'mistral',
        name: 'Mistral',
        status: 'online',
        freeModelsCount: 1,
        verifiedProtocols: ['openai'],
      ),
    ],
    models: [
      _model(
        rowId: '/models/gemini/gemini-2-flash',
        providerSlug: 'gemini',
        providerName: 'Gemini',
        displayName: 'Gemini 2.0 Flash',
        score: 92,
        contextTokens: 1000000,
        modalities: const {'text', 'vision'},
        verified: true,
      ),
      _model(
        rowId: '/models/openrouter/paid-model',
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        displayName: 'Paid Model',
        score: 80,
        contextTokens: 128000,
        noCreditCard: false,
      ),
      _model(
        rowId: '/models/mistral/long-name',
        providerSlug: 'mistral',
        providerName: 'Mistral',
        displayName: _longName,
        score: 70,
        contextTokens: 32000,
        modalities: const {'text', 'reasoning'},
      ),
    ],
    sourceUpdatedAt: DateTime.utc(2026, 12, 1, 10, 30),
    isStale: false,
    staleReason: null,
  );
}

Widget _app(
  CatalogSnapshot snapshot, {
  Map<String, ProbeRow> probes = const {},
  Set<String> newModelIds = const {},
  Set<String> favorites = const {},
  AppDatabase? db,
  UpdateInfo? update,
}) {
  final database = db ?? AppDatabase(NativeDatabase.memory());
  if (db == null) addTearDown(database.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      modelDetailsAssetProvider.overrideWith(
        (ref) async => const <String, ModelDetail>{},
      ),
      catalogProvider.overrideWith((ref) => Stream.value(snapshot)),
      latestProbesProvider.overrideWith((ref) => Stream.value(probes)),
      newModelIdsProvider.overrideWith((ref) => Stream.value(newModelIds)),
      favoritesProvider.overrideWith((ref) => Stream.value(favorites)),
      updateInfoProvider.overrideWith((ref) async => update),
      detailHtmlLoaderProvider.overrideWithValue((_) async => _detailHtml),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
    ],
    child: const FreeLlmFinderApp(),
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

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('renders every model from the snapshot', (tester) async {
    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
    expect(find.text('Paid Model'), findsOneWidget);
    expect(find.text(_longName), findsOneWidget);
  });

  testWidgets('search narrows the list to matching models', (tester) async {
    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'gemini');
    await tester.pumpAndSettle();

    expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
    expect(find.text('Paid Model'), findsNothing);
    expect(find.text(_longName), findsNothing);
  });

  testWidgets('no-credit-card filter hides card-requiring models',
      (tester) async {
    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.noCreditCard));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
    expect(find.text('Paid Model'), findsNothing);
    expect(find.text(_longName), findsOneWidget);
  });

  testWidgets('app renders right-to-left', (tester) async {
    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomeScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('long model names do not overflow a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    expect(find.text(_longName), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a model opens its detail route', (tester) async {
    await tester.pumpWidget(_app(_snapshot()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gemini 2.0 Flash'));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.modelDetail), findsOneWidget);
    expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
    expect(find.text('gemini-2-flash'), findsOneWidget);
  });

  testWidgets('shows the stale-data banner with reason and last update',
      (tester) async {
    final base = _snapshot();
    final stale = CatalogSnapshot(
      providers: base.providers,
      models: base.models,
      sourceUpdatedAt: base.sourceUpdatedAt,
      isStale: true,
      staleReason: 'network unavailable',
    );

    await tester.pumpWidget(_app(stale));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.staleData), findsOneWidget);
    expect(find.text('network unavailable'), findsOneWidget);
    expect(find.textContaining(StringsFa.lastUpdated), findsOneWidget);
  });

  testWidgets('shows the latest successful probe date on the tile',
      (tester) async {
    const rowId = '/models/gemini/gemini-2-flash';
    final probedAt = DateTime.now().subtract(const Duration(days: 1));

    await tester.pumpWidget(
      _app(
        _snapshot(),
        probes: {
          rowId: _probe(rowId: rowId, ok: true, probedAt: probedAt),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text(formatProbeDate(probedAt)), findsOneWidget);
    expect(find.text(StringsFa.needsRetest), findsNothing);
  });

  testWidgets('marks a probe older than seven days as needing a retest',
      (tester) async {
    const rowId = '/models/gemini/gemini-2-flash';
    final probedAt = DateTime.now().subtract(const Duration(days: 10));

    await tester.pumpWidget(
      _app(
        _snapshot(),
        probes: {
          rowId: _probe(rowId: rowId, ok: true, probedAt: probedAt),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.needsRetest), findsOneWidget);
    expect(find.text(formatProbeDate(probedAt)), findsNothing);
  });

  testWidgets('tapping the star adds the model to favorites', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(_app(_snapshot(), db: db));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star), findsNothing);
    expect(find.byIcon(Icons.star_border), findsNWidgets(3));

    await tester.tap(find.byIcon(Icons.star_border).first);
    await tester.pumpAndSettle();

    final rows = await db.select(db.favorites).get();
    expect(rows, hasLength(1));
  });

  testWidgets('favorites-only filter hides non-starred models',
      (tester) async {
    const geminiRowId = '/models/gemini/gemini-2-flash';

    await tester.pumpWidget(
      _app(_snapshot(), favorites: const {geminiRowId}),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.favoritesOnly));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
    expect(find.text('Paid Model'), findsNothing);
    expect(find.text(_longName), findsNothing);
  });

  testWidgets('shows an update banner when a newer release exists',
      (tester) async {
    await tester.pumpWidget(
      _app(
        _snapshot(),
        update: const UpdateInfo(
          latestVersion: '1.2.0',
          releaseUrl: 'https://example.com/release',
          isNewer: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.updateAvailable('1.2.0')), findsOneWidget);
    expect(find.text(StringsFa.download), findsOneWidget);
  });

  testWidgets('shows the new-model badge and banner', (tester) async {
    const rowId = '/models/gemini/gemini-2-flash';

    await tester.pumpWidget(
      _app(_snapshot(), newModelIds: const {rowId}),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.newBadge), findsOneWidget);
    expect(find.text(StringsFa.newModelsBanner(1)), findsOneWidget);
    expect(find.text(StringsFa.markSeen), findsOneWidget);
  });

  testWidgets('shows a failure icon for the latest failed probe',
      (tester) async {
    const rowId = '/models/gemini/gemini-2-flash';
    final probedAt = DateTime.now().subtract(const Duration(days: 1));

    await tester.pumpWidget(
      _app(
        _snapshot(),
        probes: {
          rowId: _probe(rowId: rowId, ok: false, probedAt: probedAt),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.cancel), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);
  });
}
