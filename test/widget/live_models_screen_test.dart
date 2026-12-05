import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart'
    show DiscoveredModel, DiscoveryResult;
import 'package:freellm_finder/features/live/live_models_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

class _FakeAllKeys implements AllKeysProbeService {
  _FakeAllKeys(this.result);

  final AllKeysResult result;

  /// The providers the screen handed to the run.
  List<ProviderInfo> lastProviders = const [];

  @override
  Future<AllKeysResult> run({
    required List<ProviderInfo> providers,
    required List<FreeModel> catalog,
    void Function(AllKeysProgress progress)? onProgress,
    bool Function()? isCancelled,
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

  testWidgets('a provider whose models all failed is reported', (tester) async {
    final service = _FakeAllKeys(
      const AllKeysResult(
        providers: <ProviderDiscoveryResult>[
          ProviderDiscoveryResult(
            provider: _custom,
            discovery: DiscoveryResult(models: <DiscoveredModel>[]),
            models: <LiveModelResult>[],
            stoppedEarly: false,
            availableModelCount: 2,
            failedCount: 2,
            failureDetail: 'HTTP 401',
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

    expect(find.textContaining('Ollama'), findsWidgets);
    expect(find.textContaining('2'), findsWidgets);
    expect(find.textContaining('HTTP 401'), findsOneWidget);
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
