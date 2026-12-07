import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/features/providers/providers_screen.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/custom_provider_probe_service.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';
import 'package:freellm_finder/providers.dart';

import '../support/fake_custom_provider_repository.dart';
import '../support/sqlite_test_config.dart';

const _openRouter = ProviderInfo(
  slug: 'openrouter',
  name: 'OpenRouter',
  baseUrl: 'https://openrouter.ai/api/v1',
  apiKeyUrl: 'https://openrouter.ai/keys',
  status: 'Operational',
  freeModelsCount: 20,
  verifiedProtocols: ['OpenAI Chat Completions'],
);

const _cloudflare = ProviderInfo(
  slug: 'cloudflare-workers-ai',
  name: 'Cloudflare Workers AI',
  baseUrl: 'https://api.cloudflare.com/client/v4/accounts/{id}/ai/run',
  apiKeyUrl: 'https://dash.cloudflare.com/profile/api-tokens',
  status: 'Operational',
  freeModelsCount: 24,
  verifiedProtocols: ['Cloudflare Workers AI native run'],
);

const _ollama = ProviderInfo(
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

const _ollamaAuto = ProviderInfo(
  slug: 'custom-ollama-auto',
  name: 'Ollama Auto',
  baseUrl: 'http://192.168.1.10:11434/v1',
  status: 'دستی',
  freeModelsCount: 0,
  verifiedProtocols: <String>[],
  isCustom: true,
  apiFormat: 'OpenAI Chat Completions',
);

FreeModel _model({
  required String rowId,
  String providerSlug = 'openrouter',
  required String displayName,
  int? score,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: providerSlug,
    providerName: 'OpenRouter',
    displayName: displayName,
    detailPath: '/models/$providerSlug/$rowId',
    score: score,
    modalities: const {'text'},
    noCreditCard: true,
    verified: true,
    free: true,
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot({
  List<ProviderInfo> providers = const [_openRouter, _cloudflare],
  List<FreeModel> models = const [],
}) {
  return CatalogSnapshot(
    providers: providers,
    models: models,
    sourceUpdatedAt: null,
    isStale: false,
    staleReason: null,
  );
}

class _FakeProviderProbeRunner implements ProviderProbeRunner {
  _FakeProviderProbeRunner(this._run);

  final Future<ProviderProbeSummary> Function(
    ProviderInfo provider,
    List<FreeModel> models,
    void Function(int done, int total)? onProgress,
  ) _run;

  int calls = 0;
  ProviderInfo? lastProvider;

  @override
  Future<ProviderProbeSummary> runProviderProbe({
    required ProviderInfo provider,
    required List<FreeModel> models,
    void Function(int done, int total)? onProgress,
  }) {
    calls++;
    lastProvider = provider;
    return _run(provider, models, onProgress);
  }
}

ProviderProbeRunner _noopRunner() {
  return _FakeProviderProbeRunner(
    (provider, models, onProgress) async => ProviderProbeSummary(
      providerSlug: provider.slug,
      outcomes: const [],
      stoppedEarly: false,
    ),
  );
}

/// A custom-provider probe runner that records the calls it receives.
class _FakeCustomProbeRunner implements CustomProviderProbeRunner {
  _FakeCustomProbeRunner({this.summary});

  /// The summary returned instead of the default empty one.
  final ProviderProbeSummary? summary;

  int calls = 0;
  ProviderInfo? lastProvider;

  @override
  Future<ProviderProbeSummary> run({
    required ProviderInfo provider,
    void Function(int done, int total)? onProgress,
  }) async {
    calls++;
    lastProvider = provider;
    onProgress?.call(1, 1);
    return summary ??
        ProviderProbeSummary(
          providerSlug: provider.slug,
          outcomes: const [],
          stoppedEarly: false,
        );
  }
}

/// In-memory secure storage for the widget tests.
class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

Widget _app({
  required CatalogSnapshot snapshot,
  required ProviderProbeRunner runner,
  Set<String> savedKeys = const {},
  List<ProviderInfo> providers = const [],
  FakeCustomProviderRepository? repository,
}) {
  return ProviderScope(
    overrides: [
      catalogProvider.overrideWith((ref) => Stream.value(snapshot)),
      savedKeysProvider.overrideWith((ref) async => savedKeys),
      providerProbeServiceProvider.overrideWithValue(runner),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
      effectiveProvidersProvider.overrideWithValue(
        providers.isEmpty ? snapshot.providers : providers,
      ),
      if (repository != null)
        customProviderRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const ProvidersScreen(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('lists providers with status, base URL and free model count',
      (tester) async {
    await tester.pumpWidget(
      _app(snapshot: _snapshot(), runner: _noopRunner()),
    );
    await tester.pumpAndSettle();

    expect(find.text('OpenRouter'), findsOneWidget);
    expect(find.text('Cloudflare Workers AI'), findsOneWidget);
    expect(find.text('https://openrouter.ai/api/v1'), findsOneWidget);
    expect(find.text(StringsFa.freeModelsCount(20)), findsOneWidget);
    expect(find.text(StringsFa.freeModelsCount(24)), findsOneWidget);
    expect(find.text('Operational'), findsNWidgets(2));
  });

  testWidgets('test button is disabled without a saved key and shows a hint',
      (tester) async {
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_openRouter]),
        runner: _noopRunner(),
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    expect(button.onPressed, isNull);
    expect(find.text(StringsFa.providerTestNeedsKey), findsOneWidget);
    expect(find.text(StringsFa.manageKeys), findsOneWidget);
  });

  testWidgets('test button is enabled with a saved key', (tester) async {
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_openRouter]),
        runner: _noopRunner(),
        savedKeys: const {'openrouter'},
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    expect(button.onPressed, isNotNull);
    expect(find.text(StringsFa.saved), findsOneWidget);
  });

  testWidgets('blocked providers stay disabled with an explanation',
      (tester) async {
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_cloudflare]),
        runner: _noopRunner(),
        savedKeys: const {'cloudflare-workers-ai'},
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    expect(button.onPressed, isNull);
    expect(find.text(StringsFa.testUnavailableCloudflare), findsOneWidget);
  });

  testWidgets('running a batch shows progress and then the summary',
      (tester) async {
    final completer = Completer<ProviderProbeSummary>();
    final runner = _FakeProviderProbeRunner((provider, models, onProgress) {
      onProgress?.call(1, 2);
      return completer.future;
    });
    final first = _model(rowId: 'one', displayName: 'Model One', score: 20);
    final second = _model(rowId: 'two', displayName: 'Model Two', score: 10);

    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(
          providers: const [_openRouter],
          models: [first, second],
        ),
        runner: runner,
        savedKeys: const {'openrouter'},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    await tester.pump();

    expect(find.text(StringsFa.providerTestProgress(1, 2)), findsOneWidget);

    completer.complete(
      ProviderProbeSummary(
        providerSlug: 'openrouter',
        outcomes: [
          ProviderProbeOutcome(
            model: first,
            result: const ProbeResult(
              ok: true,
              message: StringsFa.probeSuccess,
              latency: Duration(seconds: 1),
            ),
          ),
          ProviderProbeOutcome(
            model: second,
            result: const ProbeResult(
              ok: false,
              message: StringsFa.probeInvalidKey,
              latency: Duration(milliseconds: 400),
            ),
          ),
        ],
        stoppedEarly: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(runner.calls, 1);
    expect(runner.lastProvider?.slug, 'openrouter');
    expect(find.text(StringsFa.providerTestSummary(1, 2)), findsOneWidget);
    expect(find.text('Model One'), findsOneWidget);
    expect(find.text('Model Two'), findsOneWidget);
    expect(find.textContaining(StringsFa.probeSuccess), findsOneWidget);
    expect(find.textContaining(StringsFa.probeInvalidKey), findsOneWidget);
  });

  testWidgets('a rate-limited batch shows the 429 message', (tester) async {
    final model = _model(rowId: 'one', displayName: 'Model One', score: 20);
    final runner =
        _FakeProviderProbeRunner((provider, models, onProgress) async {
      onProgress?.call(1, 1);
      return ProviderProbeSummary(
        providerSlug: provider.slug,
        outcomes: [
          ProviderProbeOutcome(
            model: model,
            result: const ProbeResult(
              ok: false,
              message: StringsFa.probeRateLimited,
              latency: Duration.zero,
              httpStatus: 429,
            ),
          ),
        ],
        stoppedEarly: true,
      );
    });

    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(
          providers: const [_openRouter],
          models: [model],
        ),
        runner: runner,
        savedKeys: const {'openrouter'},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.providerTestRateLimited), findsOneWidget);
    expect(find.text(StringsFa.providerTestNone), findsOneWidget);
  });

  testWidgets('an empty batch shows the empty message', (tester) async {
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_openRouter]),
        runner: _noopRunner(),
        savedKeys: const {'openrouter'},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, StringsFa.testProvider),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.providerTestEmpty), findsOneWidget);
  });

  testWidgets('the more menu opens the providers screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith(
            (ref) => Stream.value(_snapshot(providers: const [_openRouter])),
          ),
          savedKeysProvider.overrideWith((ref) async => const <String>{}),
          providerProbeServiceProvider.overrideWithValue(_noopRunner()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          effectiveProvidersProvider.overrideWithValue(const [_openRouter]),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.providers));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.providers), findsOneWidget);
    expect(find.text('OpenRouter'), findsOneWidget);
  });

  testWidgets('custom providers show a manual badge', (tester) async {
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_ollama, _ollamaAuto]),
        runner: _noopRunner(),
        providers: const [_ollama, _ollamaAuto],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ollama'), findsOneWidget);
    expect(find.text('Ollama Auto'), findsOneWidget);
    expect(find.text(StringsFa.customProviderStatus), findsNWidgets(2));
    expect(find.text(StringsFa.freeModelsCount(2)), findsOneWidget);
    expect(find.text(StringsFa.customProviderAutoModels), findsOneWidget);
    expect(find.text(StringsFa.getApiKey), findsNothing);
  });

  testWidgets('the add button opens the custom provider form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith(
            (ref) => Stream.value(_snapshot(providers: const [_openRouter])),
          ),
          savedKeysProvider.overrideWith((ref) async => const <String>{}),
          providerProbeServiceProvider.overrideWithValue(_noopRunner()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          effectiveProvidersProvider.overrideWithValue(const [_openRouter]),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.providers));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.addCustomProvider), findsOneWidget);
  });

  testWidgets('deleting a custom provider asks for confirmation',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = FakeCustomProviderRepository(
      db: db,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_ollama]),
        runner: _noopRunner(),
        providers: const [_ollama],
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.deleteCustomProvider), findsOneWidget);
    expect(find.text(StringsFa.deleteCustomProviderConfirm), findsOneWidget);

    await tester.tap(find.text(StringsFa.cancel));
    await tester.pumpAndSettle();

    expect(repository.deleted, isEmpty);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.delete));
    await tester.pumpAndSettle();

    expect(repository.deleted, <String>['custom-ollama']);
  });

  testWidgets('a key that cannot be restored is reported to the user',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = FakeCustomProviderRepository(
      db: db,
      keys: KeyStore(storage: _MemoryStorage()),
    );
    repository.deleteError = const CustomProviderKeyLostException();

    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_ollama]),
        runner: _noopRunner(),
        providers: const [_ollama],
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.delete));
    await tester.pumpAndSettle();

    expect(
        find.text(StringsFa.customProviderDeleteKeyLostError), findsOneWidget);
  });

  testWidgets('a lost key is still reported when the card is gone',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = FakeCustomProviderRepository(
      db: db,
      keys: KeyStore(storage: _MemoryStorage()),
    );
    final gate = Completer<void>();
    repository.deleteGate = gate;
    repository.deleteError = const CustomProviderKeyLostException();

    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(providers: const [_ollama]),
        runner: _noopRunner(),
        providers: const [_ollama],
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.delete));
    await tester.pump();

    // The provider card disappears while the delete is still running.
    await tester.pumpWidget(
      _app(
        snapshot: _snapshot(),
        runner: _noopRunner(),
        providers: const [],
        repository: repository,
      ),
    );
    await tester.pump();

    gate.complete();
    await tester.pumpAndSettle();

    // The message still reaches the user: the messenger belongs to the app.
    expect(
        find.text(StringsFa.customProviderDeleteKeyLostError), findsOneWidget);
  });

  testWidgets('custom providers stay visible when the catalog fails',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider
              .overrideWith((ref) => Stream.error(Exception('boom'))),
          savedKeysProvider.overrideWith((ref) async => const <String>{}),
          providerProbeServiceProvider.overrideWithValue(_noopRunner()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          effectiveProvidersProvider.overrideWithValue(const [_ollama]),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ProvidersScreen(),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ollama'), findsOneWidget);
    expect(find.text(StringsFa.loadError), findsNothing);
  });

  testWidgets('a failed custom provider test shows the real error',
      (tester) async {
    final runner = _FakeCustomProbeRunner(
      summary: const ProviderProbeSummary(
        providerSlug: 'custom-ollama',
        outcomes: [],
        stoppedEarly: false,
        error: StringsFa.discoveryInvalidKey,
        technicalDetail: 'HTTP 401',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith(
            (ref) => Stream.value(_snapshot(providers: const [_ollama])),
          ),
          savedKeysProvider
              .overrideWith((ref) async => const {'custom-ollama'}),
          providerProbeServiceProvider.overrideWithValue(_noopRunner()),
          customProviderProbeServiceProvider.overrideWithValue(runner),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          effectiveProvidersProvider.overrideWithValue(const [_ollama]),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ProvidersScreen(),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester
        .tap(find.widgetWithText(OutlinedButton, StringsFa.testProvider));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.discoveryInvalidKey), findsOneWidget);
    expect(find.text(StringsFa.providerTestEmpty), findsNothing);
  });

  testWidgets('testing a custom provider uses the custom probe service',
      (tester) async {
    final runner = _FakeCustomProbeRunner();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith(
            (ref) => Stream.value(_snapshot(providers: const [_ollama])),
          ),
          savedKeysProvider
              .overrideWith((ref) async => const {'custom-ollama'}),
          providerProbeServiceProvider.overrideWithValue(_noopRunner()),
          customProviderProbeServiceProvider.overrideWithValue(runner),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          effectiveProvidersProvider.overrideWithValue(const [_ollama]),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ProvidersScreen(),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester
        .tap(find.widgetWithText(OutlinedButton, StringsFa.testProvider));
    await tester.pumpAndSettle();

    expect(runner.calls, 1);
    expect(runner.lastProvider?.slug, 'custom-ollama');
  });
}
