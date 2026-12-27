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
import 'package:freellm_finder/features/live/single_provider_test_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/fa_digits.dart';

import '../support/sqlite_test_config.dart';

const _groq = ProviderInfo(
  slug: 'groq',
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
  status: 'Operational',
  freeModelsCount: 2,
  verifiedProtocols: ['OpenAI Chat Completions'],
);

const _openRouter = ProviderInfo(
  slug: 'openrouter',
  name: 'OpenRouter',
  baseUrl: 'https://openrouter.ai/api/v1',
  status: 'Operational',
  freeModelsCount: 1,
  verifiedProtocols: ['OpenAI Chat Completions'],
);

class _FakeAllKeys implements AllKeysProbeService {
  @override
  int get providerConcurrency => 6;

  @override
  Duration get modelGap => Duration.zero;

  @override
  Duration get rateLimitRetryWait => Duration.zero;

  int calls = 0;
  String? lastOnlyProviderSlug;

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
    calls++;
    lastOnlyProviderSlug = onlyProviderSlug;
    final provider = providers.firstWhere(
      (candidate) => candidate.slug == onlyProviderSlug,
    );
    final models = <LiveModelResult>[
      LiveModelResult(
        provider: provider,
        modelId: 'model-live',
        result: const ProbeResult(
          ok: true,
          message: StringsFa.probeSuccess,
          latency: Duration(milliseconds: 120),
        ),
        rank: const CodingRank(score: 50, source: 'family'),
      ),
      LiveModelResult(
        provider: provider,
        modelId: 'model-dead',
        result: const ProbeResult(
          ok: false,
          message: StringsFa.probeInvalidKey,
          latency: Duration(milliseconds: 80),
          httpStatus: 401,
        ),
        rank: const CodingRank(score: 40, source: 'family'),
      ),
    ];
    for (final model in models) {
      onModelResult?.call(model);
    }
    return AllKeysResult(
      providers: <ProviderDiscoveryResult>[
        ProviderDiscoveryResult(
          provider: provider,
          discovery: const DiscoveryResult(
            models: <DiscoveredModel>[
              DiscoveredModel(id: 'model-live'),
              DiscoveredModel(id: 'model-dead'),
            ],
          ),
          models: models,
          
          availableModelCount: 2,
          selectedModelCount: 2,
        ),
      ],
      liveModels: <LiveModelResult>[models.first],
      firstAnswered: models.first,
    );
  }
}

Widget _app({required _FakeAllKeys service, required Set<String> savedKeys}) {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider.overrideWith(
        (ref) => Stream.value(
          const CatalogSnapshot(
            providers: [_groq, _openRouter],
            models: [],
            sourceUpdatedAt: null,
            isStale: false,
            staleReason: null,
          ),
        ),
      ),
      effectiveProvidersProvider.overrideWithValue(const [_groq, _openRouter]),
      savedKeysProvider.overrideWith((ref) async => savedKeys),
      allKeysProbeServiceProvider.overrideWithValue(service),
    ],
    child: const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleProviderTestScreen(slug: 'groq'),
      ),
    ),
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('tests only the selected provider and lists live models', (
    tester,
  ) async {
    final service = _FakeAllKeys();
    await tester.pumpWidget(_app(service: service, savedKeys: const {'groq'}));
    await tester.pumpAndSettle();

    expect(service.calls, 1);
    expect(service.lastOnlyProviderSlug, 'groq');
    expect(find.text('model-live'), findsOneWidget);
    expect(find.text('model-dead'), findsOneWidget);
    expect(
      find.text(faDigits(StringsFa.singleProviderSummary(1, 2))),
      findsOneWidget,
    );
  });

  testWidgets('without a saved key it explains instead of probing', (
    tester,
  ) async {
    final service = _FakeAllKeys();
    await tester.pumpWidget(_app(service: service, savedKeys: const {}));
    await tester.pumpAndSettle();

    expect(service.calls, 0);
    expect(find.text(StringsFa.singleProviderNoKey), findsOneWidget);
    expect(find.text(StringsFa.singleProviderAddKey), findsOneWidget);
  });
}
