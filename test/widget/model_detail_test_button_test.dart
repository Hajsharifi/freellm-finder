import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/features/model_detail/model_detail_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_service.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

const _detailHtml = '''
<section class="api-details">
  <div class="api-details-grid">
    <div class="api-detail">
      <span>Base URL</span>
      <div class="api-detail-value">
        <code>https://openrouter.ai/api/v1</code>
      </div>
    </div>
    <div class="api-detail">
      <span>Model ID</span>
      <div class="api-detail-value">
        <code>baidu/ernie-5.5-flash-preview:free</code>
      </div>
    </div>
    <div class="api-detail">
      <span>API format</span>
      <strong>OpenAI Chat Completions</strong>
    </div>
  </div>
</section>
''';

const _openRouterRowId = '/models/openrouter/baidu-ernie-5-5-flash-preview';
const _cloudflareRowId = '/models/cloudflare-workers-ai/llama-3-8b';

/// Fake probe runner that records calls and returns a canned result.
class _FakeProbeRunner implements ProbeRunner {
  _FakeProbeRunner(this.result);

  final ProbeResult result;
  int calls = 0;
  FreeModel? lastModel;
  ModelDetail? lastDetail;

  @override
  Future<ProbeResult> runProbe(FreeModel model, ModelDetail detail) async {
    calls++;
    lastModel = model;
    lastDetail = detail;
    return result;
  }
}

FreeModel _model({
  required String rowId,
  required String providerSlug,
  required String providerName,
  required String displayName,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: providerSlug,
    providerName: providerName,
    displayName: displayName,
    detailPath: rowId,
    score: 82,
    contextTokens: 1024000,
    modalities: const {'text'},
    rateLimitText: '200 req/day (free tier)',
    noCreditCard: true,
    verified: true,
    free: true,
    releasedAt: DateTime.utc(2026, 11, 23),
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot() {
  return CatalogSnapshot(
    providers: const [
      ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        baseUrl: 'https://openrouter.ai/api/v1',
        apiKeyUrl: 'https://openrouter.ai/workspaces/default/keys',
        status: 'Operational',
        freeModelsCount: 20,
        verifiedProtocols: ['OpenAI Chat Completions'],
      ),
      ProviderInfo(
        slug: 'cloudflare-workers-ai',
        name: 'Cloudflare Workers AI',
        baseUrl: 'https://api.cloudflare.com/client/v4/accounts/{id}/ai/run',
        apiKeyUrl: 'https://dash.cloudflare.com/profile/api-tokens',
        status: 'Operational',
        freeModelsCount: 24,
        verifiedProtocols: ['Cloudflare Workers AI native run'],
      ),
    ],
    models: [
      _model(
        rowId: _openRouterRowId,
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        displayName: 'baidu: ernie-5.5-flash-preview (free)',
      ),
      _model(
        rowId: _cloudflareRowId,
        providerSlug: 'cloudflare-workers-ai',
        providerName: 'Cloudflare Workers AI',
        displayName: 'Llama 3 8B Instruct',
      ),
    ],
    sourceUpdatedAt: DateTime.utc(2026, 12, 1, 10, 30),
    isStale: false,
    staleReason: null,
  );
}

Widget _app(
  CatalogSnapshot snapshot, {
  required String rowId,
  required ProbeRunner probe,
  Set<String> savedKeys = const {'openrouter'},
  DetailHtmlLoader? loader,
  AppDatabase? db,
}) {
  final database = db ?? AppDatabase(NativeDatabase.memory());
  if (db == null) addTearDown(database.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      favoritesProvider.overrideWith((ref) => Stream.value(const <String>{})),
      modelDetailsAssetProvider.overrideWith(
        (ref) async => const <String, ModelDetail>{},
      ),
      catalogProvider.overrideWith((ref) => Stream.value(snapshot)),
      detailHtmlLoaderProvider
          .overrideWithValue(loader ?? (_) async => _detailHtml),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
      probeServiceProvider.overrideWithValue(probe),
      savedKeysProvider.overrideWith((ref) async => savedKeys),
    ],
    child: MaterialApp(
      home: ModelDetailScreen(rowId: rowId),
    ),
  );
}

Future<void> _tapTest(WidgetTester tester) async {
  final finder = find.widgetWithText(OutlinedButton, StringsFa.test);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('tapping test shows the success message and latency',
      (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 2),
      ),
    );

    await tester.pumpWidget(
      _app(_snapshot(), rowId: _openRouterRowId, probe: fake),
    );
    await tester.pumpAndSettle();

    await _tapTest(tester);

    expect(fake.calls, 1);
    expect(fake.lastModel?.rowId, _openRouterRowId);
    expect(fake.lastDetail?.modelId, 'baidu/ernie-5.5-flash-preview:free');
    expect(find.textContaining(StringsFa.probeSuccess), findsOneWidget);
    expect(find.textContaining('ثانیه'), findsOneWidget);
  });

  testWidgets('tapping test shows the error message and latency',
      (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: false,
        message: StringsFa.probeInvalidKey,
        latency: Duration(milliseconds: 450),
      ),
    );

    await tester.pumpWidget(
      _app(_snapshot(), rowId: _openRouterRowId, probe: fake),
    );
    await tester.pumpAndSettle();

    await _tapTest(tester);

    expect(fake.calls, 1);
    expect(find.textContaining('✗ خطا'), findsOneWidget);
    expect(find.textContaining(StringsFa.probeInvalidKey), findsOneWidget);
    expect(find.textContaining('میلی‌ثانیه'), findsOneWidget);
  });

  testWidgets('test button stays disabled for Cloudflare', (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 1),
      ),
    );

    await tester.pumpWidget(
      _app(_snapshot(), rowId: _cloudflareRowId, probe: fake),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.test),
    );
    expect(button.onPressed, isNull);
    expect(find.text(StringsFa.testUnavailableCloudflare), findsOneWidget);
    expect(fake.calls, 0);
  });

  testWidgets('test button is disabled until a key is saved', (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 1),
      ),
    );

    await tester.pumpWidget(
      _app(
        _snapshot(),
        rowId: _openRouterRowId,
        probe: fake,
        savedKeys: const {},
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.test),
    );
    expect(button.onPressed, isNull);
    expect(find.text(StringsFa.testNeedsKey), findsOneWidget);
    expect(find.text(StringsFa.manageKeys), findsOneWidget);
    expect(fake.calls, 0);
  });

  testWidgets('test button is enabled once a key is saved', (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 1),
      ),
    );

    await tester.pumpWidget(
      _app(_snapshot(), rowId: _openRouterRowId, probe: fake),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.test),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('detail load failure shows a precise message', (tester) async {
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 1),
      ),
    );

    await tester.pumpWidget(
      _app(
        _snapshot(),
        rowId: _openRouterRowId,
        probe: fake,
        loader: (_) async => throw Exception('network down'),
      ),
    );
    await tester.pumpAndSettle();

    await _tapTest(tester);

    expect(fake.calls, 0);
    expect(find.textContaining(StringsFa.detailFetchFailed), findsOneWidget);
  });

  testWidgets('detail is loaded on demand when the first fetch failed',
      (tester) async {
    var calls = 0;
    final fake = _FakeProbeRunner(
      const ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: Duration(seconds: 1),
      ),
    );

    await tester.pumpWidget(
      _app(
        _snapshot(),
        rowId: _openRouterRowId,
        probe: fake,
        loader: (_) async {
          calls++;
          if (calls == 1) throw Exception('first fetch failed');
          return _detailHtml;
        },
      ),
    );
    await tester.pumpAndSettle();

    await _tapTest(tester);

    expect(calls, greaterThanOrEqualTo(2));
    expect(fake.calls, 1);
    expect(fake.lastDetail?.modelId, 'baidu/ernie-5.5-flash-preview:free');
    expect(find.textContaining(StringsFa.probeSuccess), findsOneWidget);
  });
}
