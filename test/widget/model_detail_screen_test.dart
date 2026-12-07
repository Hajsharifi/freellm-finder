import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:freellm_finder/utils/formatters.dart';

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
      <strong>OpenAI Chat Completions + OpenAI Responses</strong>
    </div>
  </div>
</section>
''';

const _openRouterRowId = '/models/openrouter/baidu-ernie-5-5-flash-preview';
const _cloudflareRowId = '/models/cloudflare-workers-ai/llama-3-8b';

FreeModel _model({
  required String rowId,
  required String providerSlug,
  required String providerName,
  required String displayName,
  int? score = 82,
  int? contextTokens = 1024000,
  Set<String> modalities = const {'text', 'reasoning'},
  String? rateLimitText = '200 req/day (free tier)',
  bool noCreditCard = true,
  bool verified = true,
  DateTime? releasedAt,
  String statusText = 'Online',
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
    rateLimitText: rateLimitText,
    noCreditCard: noCreditCard,
    verified: verified,
    free: true,
    releasedAt: releasedAt ?? DateTime.utc(2026, 11, 23),
    statusText: statusText,
  );
}

CatalogSnapshot _snapshot({
  String? apiKeyUrl = 'https://openrouter.ai/workspaces/default/keys',
}) {
  return CatalogSnapshot(
    providers: [
      ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        baseUrl: 'https://openrouter.ai/api/v1',
        apiKeyUrl: apiKeyUrl,
        status: 'Operational',
        freeModelsCount: 20,
        verifiedProtocols: const ['OpenAI Chat Completions'],
      ),
      const ProviderInfo(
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
        score: 61,
        contextTokens: 8192,
        modalities: const {'text'},
        rateLimitText: '10,000 neurons/day',
        verified: false,
        statusText: 'Online',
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
  DetailHtmlLoader? loader,
  ExternalUrlLauncher? launcher,
  Set<String> favorites = const {},
  AppDatabase? db,
}) {
  final database = db ?? AppDatabase(NativeDatabase.memory());
  if (db == null) addTearDown(database.close);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      favoritesProvider.overrideWith((ref) => Stream.value(favorites)),
      modelDetailsAssetProvider.overrideWith(
        (ref) async => const <String, ModelDetail>{},
      ),
      catalogProvider.overrideWith((ref) => Stream.value(snapshot)),
      detailHtmlLoaderProvider.overrideWithValue(
        loader ?? (_) async => _detailHtml,
      ),
      externalUrlLauncherProvider.overrideWithValue(
        launcher ?? (_) async => true,
      ),
      savedKeysProvider.overrideWith((ref) async => const {'openrouter'}),
    ],
    child: MaterialApp(
      home: ModelDetailScreen(rowId: rowId),
    ),
  );
}

/// Captures platform-channel calls so clipboard writes can be asserted.
List<MethodCall> _captureClipboard(WidgetTester tester) {
  final calls = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });
  return calls;
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('shows catalog data and parsed API details', (tester) async {
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    expect(
      find.text('baidu: ernie-5.5-flash-preview (free)'),
      findsOneWidget,
    );
    expect(find.text('OpenRouter'), findsOneWidget);
    expect(find.text('82'), findsOneWidget);
    expect(find.text('1.0M'), findsOneWidget);
    expect(find.text('200 req/day (free tier)'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text(formatDate(DateTime.utc(2026, 11, 23))), findsOneWidget);
    expect(find.text(StringsFa.verified), findsOneWidget);
    expect(find.text(StringsFa.noCreditCardShort), findsOneWidget);

    expect(find.text('baidu/ernie-5.5-flash-preview:free'), findsOneWidget);
    expect(find.text('https://openrouter.ai/api/v1'), findsOneWidget);
    expect(
      find.text('OpenAI Chat Completions + OpenAI Responses'),
      findsOneWidget,
    );
  });

  testWidgets('get API key button is enabled when the provider has a key URL',
      (tester) async {
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, StringsFa.getApiKey),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('get API key button is disabled without a provider key URL',
      (tester) async {
    await tester.pumpWidget(
      _app(_snapshot(apiKeyUrl: null), rowId: _openRouterRowId),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, StringsFa.getApiKey),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('get API key opens the provider key page', (tester) async {
    Uri? opened;
    await tester.pumpWidget(
      _app(
        _snapshot(),
        rowId: _openRouterRowId,
        launcher: (url) async {
          opened = url;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();

    final finder = find.widgetWithText(FilledButton, StringsFa.getApiKey);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();

    expect(
      opened,
      equals(Uri.parse('https://openrouter.ai/workspaces/default/keys')),
    );
  });

  testWidgets('test button is disabled for Cloudflare with an explanation',
      (tester) async {
    await tester.pumpWidget(_app(_snapshot(), rowId: _cloudflareRowId));
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.test),
    );
    expect(button.onPressed, isNull);
    expect(find.text(StringsFa.testUnavailableCloudflare), findsOneWidget);
  });

  testWidgets('test button is enabled for OpenAI-compatible providers',
      (tester) async {
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.test),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('star button adds the model to favorites', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _app(_snapshot(), rowId: _openRouterRowId, db: db),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);

    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();

    final rows = await db.select(db.favorites).get();
    expect(rows, hasLength(1));
  });

  testWidgets('keeps catalog data when the detail fetch fails', (tester) async {
    await tester.pumpWidget(
      _app(
        _snapshot(),
        rowId: _openRouterRowId,
        loader: (_) async => throw Exception('network down'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('baidu: ernie-5.5-flash-preview (free)'),
      findsOneWidget,
    );
    expect(find.text('82'), findsOneWidget);
    expect(find.text(StringsFa.apiDetailsUnavailable), findsOneWidget);
  });

  testWidgets('shows the freellm page button', (tester) async {
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(OutlinedButton, StringsFa.freellmPage),
      findsOneWidget,
    );
  });

  testWidgets('copy button next to Model ID copies the exact model ID',
      (tester) async {
    final calls = _captureClipboard(tester);
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    final row = find
        .ancestor(
          of: find.text('baidu/ernie-5.5-flash-preview:free'),
          matching: find.byType(Row),
        )
        .first;
    final copyButton =
        find.descendant(of: row, matching: find.byIcon(Icons.copy));
    await tester.ensureVisible(copyButton);
    await tester.tap(copyButton);
    await tester.pumpAndSettle();

    final setData =
        calls.where((call) => call.method == 'Clipboard.setData').toList();
    expect(setData, hasLength(1));
    expect(
      (setData.single.arguments as Map)['text'],
      'baidu/ernie-5.5-flash-preview:free',
    );
    expect(find.text(StringsFa.copied), findsOneWidget);
  });

  testWidgets('copy curl button copies a command with the API key placeholder',
      (tester) async {
    final calls = _captureClipboard(tester);
    await tester.pumpWidget(_app(_snapshot(), rowId: _openRouterRowId));
    await tester.pumpAndSettle();

    final button = find.text(StringsFa.copyCurl);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    final setData =
        calls.where((call) => call.method == 'Clipboard.setData').toList();
    expect(setData, hasLength(1));
    final command = (setData.single.arguments as Map)['text'] as String;

    expect(command, contains(r'$API_KEY'));
    expect(command, contains('baidu/ernie-5.5-flash-preview:free'));
    expect(command, contains('https://openrouter.ai/api/v1'));
    expect(command, contains('/chat/completions'));
    expect(command, isNot(contains('sk-')));
  });
}
