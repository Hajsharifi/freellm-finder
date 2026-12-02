import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/features/live/live_models_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

class _FakeAllKeys implements AllKeysProbeService {
  _FakeAllKeys(this.result);

  final AllKeysResult result;

  @override
  Future<AllKeysResult> run({
    required List<ProviderInfo> providers,
    required List<FreeModel> catalog,
    void Function(AllKeysProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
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

Widget _app({
  required List<LiveModelRow> rows,
  AllKeysResult? result,
}) {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
      liveModelsProvider.overrideWith((ref) => Stream.value(rows)),
      allKeysProbeServiceProvider.overrideWithValue(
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

  testWidgets('shows stored live models sorted by coding rank',
      (tester) async {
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
}
