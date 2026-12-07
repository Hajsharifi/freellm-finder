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
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

const String _rowId = '/models/openrouter/model-a';

const CatalogSnapshot _snapshot = CatalogSnapshot(
  providers: <ProviderInfo>[
    ProviderInfo(
      slug: 'openrouter',
      name: 'OpenRouter',
      baseUrl: 'https://openrouter.ai/api/v1',
      apiKeyUrl: 'https://openrouter.ai/workspaces/default/keys',
      status: 'Operational',
      freeModelsCount: 20,
      verifiedProtocols: <String>['OpenAI Chat Completions'],
    ),
  ],
  models: <FreeModel>[
    FreeModel(
      rowId: _rowId,
      providerSlug: 'openrouter',
      providerName: 'OpenRouter',
      displayName: 'Model A',
      detailPath: _rowId,
      modalities: <String>{'text'},
      noCreditCard: true,
      verified: true,
      free: true,
      statusText: 'Online',
    ),
  ],
  sourceUpdatedAt: null,
  isStale: false,
  staleReason: null,
);

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('the model detail screen shows the capability matrix',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          catalogProvider.overrideWith((ref) => Stream.value(_snapshot)),
          modelDetailsAssetProvider.overrideWith(
            (ref) async => const <String, ModelDetail>{
              _rowId: ModelDetail(
                modelId: 'vendor/model-a',
                baseUrl: 'https://openrouter.ai/api/v1',
                apiFormat: 'OpenAI Chat Completions',
              ),
            },
          ),
          detailHtmlLoaderProvider.overrideWithValue(
            (_) async => throw Exception('no network in the test'),
          ),
          savedKeysProvider.overrideWith((ref) async => const {'openrouter'}),
        ],
        child: const MaterialApp(
          home: ModelDetailScreen(rowId: _rowId),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.capabilityMatrix), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, StringsFa.capabilityTest),
      findsOneWidget,
    );

    // Unmount the tree and let Drift's stream-close timer fire.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
