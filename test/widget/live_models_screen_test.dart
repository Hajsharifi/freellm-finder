import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/discovery/coding_rank.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart'
    show DiscoveredModel, DiscoveryResult;
import 'package:freellm_finder/features/live/live_models_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

class _FakeAllKeys implements AllKeysProbeService {
  @override
  int get providerConcurrency => 6;

  @override
  Duration get modelGap => Duration.zero;

  @override
  Duration get rateLimitRetryWait => Duration.zero;

  _FakeAllKeys(this.result);

  final AllKeysResult result;

  /// The providers the screen handed to the run.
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
    lastProviders = providers;
    return result;
  }
}

LiveModelRow _row({
  required String providerSlug,
  required String modelId,
  required int codingRank,
  bool ok = true,
}) {
  return LiveModelRow(
    providerSlug: providerSlug,
    modelId: modelId,
    ok: ok,
    latencyMs: 120,
    probedAt: DateTime.utc(2026, 12, 3),
    codingRank: codingRank,
    rankSource: 'family',
  );
}

CatalogSnapshot _snapshot() {
  return const CatalogSnapshot(
    providers: [
      ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        status: 'Operational',
        freeModelsCount: 1,
        verifiedProtocols: ['OpenAI Chat Completions'],
      ),
    ],
    models: [],
    sourceUpdatedAt: null,
    isStale: false,
    staleReason: null,
  );
}

const _custom = ProviderInfo(
  slug: 'custom-ollama',
  name: 'Ollama',
  baseUrl: 'http://192.168.1.10:11434/v1',
  status: 'دستی',
  freeModelsCount: 2,
  verifiedProtocols: <String>[],
  isCustom: true,
  apiFormat: 'OpenAI Chat Completions',
  modelIds: <String>['llama3.2', 'qwen2.5'],
);

/// A run in which every model of an uncapped provider failed.
AllKeysResult _manyFailures() {
  return AllKeysResult(
    providers: <ProviderDiscoveryResult>[
      ProviderDiscoveryResult(
        provider: _custom,
        discovery: const DiscoveryResult(models: <DiscoveredModel>[]),
        models: <LiveModelResult>[
          for (var index = 0; index < 40; index++)
            LiveModelResult(
              provider: _custom,
              modelId: 'model-$index',
              result: ProbeResult(
                ok: false,
                message: 'کلید نامعتبر است',
                latency: const Duration(milliseconds: 12),
                httpStatus: 401,
                technicalDetail:
                    'HTTP 401 — the key was rejected for model-$index',
              ),
              rank: const CodingRank(score: 40, source: 'family'),
            ),
        ],
        availableModelCount: 40,
        selectedModelCount: 40,
      ),
    ],
    liveModels: const <LiveModelResult>[],
  );
}

Widget _app({
  required List<LiveModelRow> rows,
  AllKeysResult? result,
  List<ProviderInfo> customProviders = const [],
  _FakeAllKeys? service,
}) {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
      customProvidersProvider.overrideWith(
        (ref) => Stream.value(customProviders),
      ),
      liveModelsProvider.overrideWith((ref) => Stream.value(rows)),
      providerOverridesProvider.overrideWith(
        (ref) => Stream.value(const <String, String>{}),
      ),
      allKeysProbeServiceProvider.overrideWithValue(
        service ??
            _FakeAllKeys(
              result ??
                  const AllKeysResult(
                    providers: <ProviderDiscoveryResult>[],
                    liveModels: <LiveModelResult>[],
                  ),
            ),
      ),
    ],
    child: const MaterialApp(home: LiveModelsScreen()),
  );
}

/// The scrollable of the page itself.
///
/// The page has exactly one scroll path: the report and the model list share
/// it, so a drag anywhere scrolls the page.
Finder _pageScrollable() {
  return find
      .descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      )
      .first;
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('shows stored live models sorted by coding rank', (tester) async {
    await tester.pumpWidget(
      _app(
        rows: [
          _row(providerSlug: 'openrouter', modelId: 'llama-3', codingRank: 72),
          _row(providerSlug: 'openrouter', modelId: 'claude-3', codingRank: 95),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('claude-3'), findsOneWidget);
    expect(find.text('llama-3'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
  });

  testWidgets('shows the empty state when nothing is stored', (tester) async {
    await tester.pumpWidget(_app(rows: const []));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.liveModelsEmpty), findsOneWidget);
  });

  testWidgets('running the test shows the progress button', (tester) async {
    await tester.pumpWidget(_app(rows: const []));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.testAllKeys), findsOneWidget);
  });

  testWidgets('the all-keys run includes custom providers', (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    // The progress indicator animates forever, so pump a few frames instead
    // of waiting for the widget tree to settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      service.lastProviders.map((provider) => provider.slug),
      containsAll(<String>['openrouter', 'custom-ollama']),
    );
  });

  testWidgets('every failed model is named with its own reason',
      (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              LiveModelResult(
                provider: _custom,
                modelId: 'llama3.2',
                result: ProbeResult(
                  ok: false,
                  message: 'کلید نامعتبر است',
                  latency: Duration(milliseconds: 12),
                  httpStatus: 401,
                  technicalDetail: 'HTTP 401',
                ),
                rank: CodingRank(score: 40, source: 'family'),
              ),
              LiveModelResult(
                provider: _custom,
                modelId: 'qwen2.5',
                result: ProbeResult(
                  ok: false,
                  message: 'مدل یافت نشد',
                  latency: Duration(milliseconds: 30),
                  httpStatus: 404,
                  technicalDetail: 'HTTP 404',
                ),
                rank: CodingRank(score: 20, source: 'family'),
              ),
            ],
                availableModelCount: 2,
            selectedModelCount: 2,
          ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Both model IDs are named, each with its own status.
    expect(find.textContaining('llama3.2'), findsWidgets);
    expect(find.textContaining('qwen2.5'), findsWidgets);
    expect(find.textContaining('401'), findsWidgets);
    expect(find.textContaining('404'), findsWidgets);
  });

  testWidgets('the report tells a refused key and a missing model apart',
      (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              LiveModelResult(
                provider: _custom,
                modelId: 'llama3.2',
                result: ProbeResult(
                  ok: false,
                  message: StringsFa.probeNoAccess,
                  latency: Duration(milliseconds: 12),
                  httpStatus: 403,
                ),
                rank: CodingRank(score: 40, source: 'family'),
              ),
              LiveModelResult(
                provider: _custom,
                modelId: 'qwen2.5',
                result: ProbeResult(
                  ok: false,
                  message: StringsFa.probeModelNotFound,
                  latency: Duration(milliseconds: 30),
                  httpStatus: 404,
                ),
                rank: CodingRank(score: 20, source: 'family'),
              ),
            ],
                availableModelCount: 2,
            selectedModelCount: 2,
          ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The two failures have to be told apart: one is the key, the other is
    // the model. A generic provider error for both would hide the cause.
    expect(find.textContaining(StringsFa.probeNoAccess), findsWidgets);
    expect(find.textContaining(StringsFa.probeModelNotFound), findsWidgets);
  });

  testWidgets('the model cap and the rate limit are reported separately',
      (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              LiveModelResult(
                provider: _custom,
                modelId: 'model-0',
                result: ProbeResult(
                  ok: true,
                  message: 'ok',
                  latency: Duration(milliseconds: 12),
                ),
                rank: CodingRank(score: 40, source: 'family'),
              ),
              LiveModelResult(
                provider: _custom,
                modelId: 'model-1',
                result: ProbeResult(
                  ok: false,
                  message: 'rate',
                  latency: Duration(milliseconds: 30),
                  httpStatus: 429,
                ),
                rank: CodingRank(score: 20, source: 'family'),
              ),
            ],
            stopReason: ProbeStopReason.rateLimit,
            availableModelCount: 12,
            selectedModelCount: 10,
            truncated: true,
          ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The cap says how many of the available models were selected, the rate
    // limit says how many were actually tested before the stop.
    expect(find.textContaining('10'), findsWidgets);
    expect(find.textContaining('12'), findsWidgets);
    expect(find.textContaining('429'), findsWidgets);
  });

  testWidgets('the cap and the rate limit report the exact counts',
      (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              LiveModelResult(
                provider: _custom,
                modelId: 'model-0',
                result: ProbeResult(
                  ok: true,
                  message: 'ok',
                  latency: Duration(milliseconds: 12),
                ),
                rank: CodingRank(score: 40, source: 'family'),
              ),
              LiveModelResult(
                provider: _custom,
                modelId: 'model-1',
                result: ProbeResult(
                  ok: false,
                  message: 'rate',
                  latency: Duration(milliseconds: 30),
                  httpStatus: 429,
                ),
                rank: CodingRank(score: 20, source: 'family'),
              ),
            ],
            stopReason: ProbeStopReason.rateLimit,
            availableModelCount: 12,
            selectedModelCount: 10,
            truncated: true,
          ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The cap line names the selected count, the rate-limit line names the
    // number of models that were actually tested.
    expect(
      find.textContaining(StringsFa.probeTruncated(10, 12)),
      findsOneWidget,
    );
    expect(
      find.textContaining(StringsFa.probeStoppedByRateLimit(2)),
      findsOneWidget,
    );
  });

  testWidgets('an unreachable stop is not reported as a rate limit',
      (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              LiveModelResult(
                provider: _custom,
                modelId: 'model-0',
                result: ProbeResult(
                  ok: false,
                  message: StringsFa.probeTimeout,
                  latency: Duration(seconds: 12),
                  errorKind: ProbeErrorKind.timeout,
                ),
                rank: CodingRank(score: 40, source: 'family'),
              ),
            ],
            stopReason: ProbeStopReason.unreachable,
          ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The stop reason is the network, so the report names that instead of
    // blaming a 429 the provider never sent.
    expect(
      find.textContaining(StringsFa.probeStoppedUnreachable(1)),
      findsOneWidget,
    );
    expect(find.textContaining('429'), findsNothing);
  });

  testWidgets('many failed models do not overflow the screen', (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _FakeAllKeys(
      AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: const DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[
              for (var index = 0; index < 40; index++)
                LiveModelResult(
                  provider: _custom,
                  modelId: 'model-$index',
                  result: const ProbeResult(
                    ok: false,
                    message: 'کلید نامعتبر است',
                    latency: Duration(milliseconds: 12),
                    httpStatus: 401,
                    technicalDetail: 'HTTP 401 — the key was rejected',
                  ),
                  rank: const CodingRank(score: 40, source: 'family'),
                ),
            ],
                availableModelCount: 40,
            selectedModelCount: 40,
          ),
        ],
        liveModels: const <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // A catalogue provider is not capped, so the failure list can be long:
    // it has to scroll instead of overflowing.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the report does not overflow on a short landscape screen',
      (tester) async {
    tester.view.physicalSize = const Size(480, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        rows: const [],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // A landscape phone leaves very little room for the button, the report
    // and the search field: the report may not push them off the screen.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the report does not overflow at a large text scale',
      (tester) async {
    tester.view.physicalSize = const Size(480, 320);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      _app(
        rows: const [],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The system font is twice as large: every fixed part of the screen grows
    // with it and the report still has to fit.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the report is part of the page, not a box of its own',
      (tester) async {
    await tester.pumpWidget(
      _app(
        rows: const [],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Forty failures are far more than the screen can show. The report may
    // not escape the screen, so it has to be content of the page's scroll
    // view: the page scrolls instead of the card.
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byKey(const ValueKey('provider-report')),
      ),
      findsOneWidget,
    );

    // A scroll box inside the report would swallow the gesture of the page:
    // the report must not have one.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('provider-report')),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );

    // The page keeps exactly one scroll path.
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the empty state has no scroll box of its own', (tester) async {
    await tester.pumpWidget(_app(rows: const []));
    await tester.pumpAndSettle();

    // The empty state sits in the page's scroll view. A scroll box inside it
    // would swallow the gesture of the page.
    expect(find.text(StringsFa.liveModelsEmpty), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      ),
      findsOneWidget,
    );
  });

  testWidgets('dragging the report scrolls the page', (tester) async {
    await tester.pumpWidget(
      _app(
        rows: [
          for (var index = 0; index < 20; index++)
            _row(
              providerSlug: 'custom-ollama',
              modelId: 'live-model-$index',
              codingRank: 50,
            ),
        ],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final page = _pageScrollable();

    // A drag over the report scrolls the page. A scroll box inside the card
    // would take the gesture instead and leave the page where it was.
    final origin =
        tester.getTopLeft(find.byKey(const ValueKey('provider-report'))) +
            const Offset(30, 30);
    await tester.dragFrom(origin, const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(tester.state<ScrollableState>(page).position.pixels, greaterThan(0));
  });

  testWidgets(
      'the model list stays reachable on a short screen with a large text',
      (tester) async {
    tester.view.physicalSize = const Size(480, 320);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      _app(
        rows: [
          _row(
              providerSlug: 'custom-ollama',
              modelId: 'llama-3',
              codingRank: 72),
        ],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // On a short screen with a large font the report may fill the whole
    // viewport. The page still has to scroll, otherwise the model list below
    // it is out of reach.
    await tester.scrollUntilVisible(
      find.text('llama-3'),
      400,
      scrollable: _pageScrollable(),
      maxScrolls: 40,
    );

    final viewportHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final tile = tester.getRect(find.text('llama-3'));
    expect(tile.top, greaterThanOrEqualTo(0));
    expect(tile.bottom, lessThanOrEqualTo(viewportHeight));
  });

  testWidgets('every failed model is reachable in the report', (tester) async {
    await tester.pumpWidget(
      _app(
        rows: const [],
        customProviders: const [_custom],
        service: _FakeAllKeys(_manyFailures()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The report is content of the page, so the last failure and its reason
    // come into view when the page is scrolled.
    final viewportHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    Rect failureRect() => tester.getRect(find.textContaining('model-39:'));
    Rect detailRect() =>
        tester.getRect(find.textContaining('rejected for model-39'));

    for (var attempt = 0; attempt < 40; attempt++) {
      final failure = failureRect();
      final detail = detailRect();
      final inside = failure.top >= 0 &&
          failure.bottom <= viewportHeight &&
          detail.top >= 0 &&
          detail.bottom <= viewportHeight;
      if (inside) break;

      // Scroll the page so the pair lands in the middle of the viewport.
      final offset = (failure.top + detail.bottom) / 2 - viewportHeight / 2;
      await tester.drag(
        _pageScrollable(),
        Offset(0, -offset.clamp(-600.0, 600.0)),
      );
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('model-39:'), findsOneWidget);
    expect(find.textContaining('rejected for model-39'), findsOneWidget);

    // The reason sits right under its model: both have to be painted in the
    // viewport, not only built.
    final failure = failureRect();
    final detail = detailRect();
    expect(failure.top, greaterThanOrEqualTo(0));
    expect(failure.bottom, lessThanOrEqualTo(viewportHeight));
    expect(detail.top, greaterThanOrEqualTo(0));
    expect(detail.bottom, lessThanOrEqualTo(viewportHeight));
  });

  testWidgets('the empty state survives a very small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(
              models: <DiscoveredModel>[],
              error: 'کلید نامعتبر است',
            ),
            models: <LiveModelResult>[],
              ),
        ],
        liveModels: <LiveModelResult>[],
      ),
    );
    await tester.pumpWidget(
      _app(rows: const [], customProviders: const [_custom], service: service),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.testAllKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // The error card takes most of the short screen: the empty state below
    // it has to scroll instead of overflowing.
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom provider names are shown next to live models',
      (tester) async {
    await tester.pumpWidget(
      _app(
        rows: [
          _row(
            providerSlug: 'custom-ollama',
            modelId: 'llama3.2',
            codingRank: 80,
          ),
        ],
        customProviders: const [_custom],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('llama3.2'), findsOneWidget);
    expect(find.textContaining('Ollama'), findsOneWidget);
  });
}
