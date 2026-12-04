import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/connection_check_service.dart';
import 'package:freellm_finder/features/custom_provider/custom_provider_form_screen.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/providers.dart';

import '../support/fake_custom_provider_repository.dart';
import '../support/sqlite_test_config.dart';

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

/// Secure storage whose write always fails.
class _FailingWriteStorage implements SecureStorageAdapter {
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('secure storage is unavailable');

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> delete(String key) async {}

  @override
  Future<Map<String, String>> readAll() async => const <String, String>{};
}

/// Secure storage whose first write fails and the next one succeeds.
class _FlakyWriteStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};
  bool failNextWrite = true;

  @override
  Future<void> write(String key, String value) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('secure storage is unavailable');
    }
    _data[key] = value;
  }

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

class _FakeConnectionCheck implements ConnectionChecker {
  _FakeConnectionCheck(this.result);

  final ConnectionCheckResult result;
  String? lastBaseUrl;

  @override
  Future<ConnectionCheckResult> check({
    required String baseUrl,
    required String apiFormat,
    required ProbeAuth auth,
  }) async {
    lastBaseUrl = baseUrl;
    return result;
  }
}

Widget _app({
  required FakeCustomProviderRepository repository,
  required KeyStore keys,
  required ConnectionChecker checkService,
  String? slug,
  List<ProviderInfo> existing = const <ProviderInfo>[],
  bool loadFails = false,
}) {
  final router = GoRouter(
    initialLocation:
        slug == null ? '/providers/custom' : '/providers/custom/$slug',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/providers/custom',
        builder: (context, state) => const CustomProviderFormScreen(),
      ),
      GoRoute(
        path: '/providers/custom/:slug',
        builder: (context, state) => CustomProviderFormScreen(
          slug: Uri.decodeComponent(state.pathParameters['slug'] ?? ''),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      customProviderRepositoryProvider.overrideWithValue(repository),
      keyStoreProvider.overrideWithValue(keys),
      connectionCheckServiceProvider.overrideWithValue(checkService),
      customProvidersProvider.overrideWith(
        (ref) => loadFails
            ? Stream.error(Exception('boom'))
            : Stream.value(existing),
      ),
    ],
    child: MaterialApp.router(
      theme: buildAppTheme(),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  late KeyStore keys;
  late AppDatabase db;

  setUp(() {
    keys = KeyStore(storage: _MemoryStorage());
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  /// Makes the whole form visible so every button is built.
  void useTallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('the form saves a custom provider', (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );

    await tester.pumpWidget(
      _app(repository: repository, keys: keys, checkService: checkService),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.customProviderName),
      'Ollama',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'http://192.168.1.10:11434/v1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.apiKey),
      'sk-test-123',
    );

    await tester.tap(find.text(StringsFa.save));
    await tester.pumpAndSettle();

    expect(repository.saved, hasLength(1));
    final saved = repository.saved.single;
    expect(saved.name, 'Ollama');
    expect(saved.baseUrl, 'http://192.168.1.10:11434/v1');
    expect(saved.apiFormat, 'OpenAI Chat Completions');
    expect(await keys.read(saved.slug), 'sk-test-123');
  });

  testWidgets('a failed key save keeps the provider and reports it',
      (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );
    final failingKeys = KeyStore(storage: _FailingWriteStorage());

    await tester.pumpWidget(
      _app(
        repository: repository,
        keys: failingKeys,
        checkService: checkService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.customProviderName),
      'Ollama',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'http://192.168.1.10:11434/v1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.apiKey),
      'sk-test-123',
    );

    await tester.tap(find.text(StringsFa.save));
    await tester.pumpAndSettle();

    expect(repository.saved, hasLength(1));
    expect(find.text(StringsFa.customProviderKeySaveError), findsOneWidget);
    expect(find.text(StringsFa.customProviderSaveError), findsNothing);
    expect(find.text(StringsFa.addCustomProvider), findsOneWidget);
  });

  testWidgets('a retry after a failed key save updates the same provider',
      (tester) async {
    useTallViewport(tester);
    final storage = _FlakyWriteStorage();
    final flakyKeys = KeyStore(storage: storage);
    final repository = FakeCustomProviderRepository(db: db, keys: flakyKeys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );

    await tester.pumpWidget(
      _app(
        repository: repository,
        keys: flakyKeys,
        checkService: checkService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.customProviderName),
      'Ollama',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'http://192.168.1.10:11434/v1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.apiKey),
      'sk-test-123',
    );

    await tester.tap(find.text(StringsFa.save));
    await tester.pumpAndSettle();
    expect(find.text(StringsFa.customProviderKeySaveError), findsOneWidget);

    await tester.tap(find.text(StringsFa.save));
    await tester.pumpAndSettle();

    expect(repository.savedSlugs, <String?>[null, 'custom-ollama']);
    expect(await flakyKeys.read('custom-ollama'), 'sk-test-123');
  });

  testWidgets('a failed load shows an error instead of a spinner',
      (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );

    await tester.pumpWidget(
      _app(
        repository: repository,
        keys: keys,
        checkService: checkService,
        slug: 'custom-ollama',
        loadFails: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.customProviderLoadError), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('the connection check suggests a working base URL',
      (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(
        addressFound: true,
        suggestedBaseUrl: 'https://api.example.com/v1',
        httpStatus: 200,
        models: <String>['llama3.2', 'qwen2.5'],
        message: '2 مدل کشف شد',
      ),
    );

    await tester.pumpWidget(
      _app(repository: repository, keys: keys, checkService: checkService),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'https://api.example.com',
    );
    await tester.tap(find.text(StringsFa.checkConnection));
    await tester.pumpAndSettle();

    expect(checkService.lastBaseUrl, 'https://api.example.com');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('custom-provider-suggested-url')))
          .data,
      'https://api.example.com/v1',
    );
    expect(find.text('2 مدل کشف شد'), findsOneWidget);

    await tester.tap(find.text(StringsFa.fillModels));
    await tester.pumpAndSettle();

    final modelsField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.customProviderModelsHint),
    );
    expect(modelsField.controller?.text, 'llama3.2\nqwen2.5');
  });

  testWidgets('the form fills the fields for an existing provider',
      (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );
    const existing = ProviderInfo(
      slug: 'custom-ollama',
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      status: 'دستی',
      freeModelsCount: 2,
      verifiedProtocols: <String>[],
      isCustom: true,
      apiFormat: 'Cohere v2',
      modelIds: <String>['llama3.2', 'qwen2.5'],
      authHeader: 'x-api-key',
    );

    await tester.pumpWidget(
      _app(
        repository: repository,
        keys: keys,
        checkService: checkService,
        slug: 'custom-ollama',
        existing: const [existing],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.editCustomProvider), findsOneWidget);

    final nameField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.customProviderName),
    );
    expect(nameField.controller?.text, 'Ollama');

    final baseUrlField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.baseUrl),
    );
    expect(baseUrlField.controller?.text, 'http://192.168.1.10:11434/v1');

    final modelsField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.customProviderModelsHint),
    );
    expect(modelsField.controller?.text, 'llama3.2\nqwen2.5');

    final headerField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.customProviderAuthHeader),
    );
    expect(headerField.controller?.text, 'x-api-key');

    // The stored key is never read back into the form.
    final keyField = tester.widget<TextField>(
      find.widgetWithText(TextField, StringsFa.apiKey),
    );
    expect(keyField.controller?.text, isEmpty);
  });

  testWidgets('an http base URL warns that the key is not encrypted',
      (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );

    await tester.pumpWidget(
      _app(repository: repository, keys: keys, checkService: checkService),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.customProviderCleartextWarning), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'http://192.168.1.10:11434/v1',
    );
    await tester.pump();

    expect(find.text(StringsFa.customProviderCleartextWarning), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, StringsFa.baseUrl),
      'https://api.example.com/v1',
    );
    await tester.pump();

    expect(find.text(StringsFa.customProviderCleartextWarning), findsNothing);
  });

  testWidgets('a blank name blocks saving', (tester) async {
    useTallViewport(tester);
    final repository = FakeCustomProviderRepository(db: db, keys: keys);
    final checkService = _FakeConnectionCheck(
      const ConnectionCheckResult(addressFound: false),
    );

    await tester.pumpWidget(
      _app(repository: repository, keys: keys, checkService: checkService),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.save));
    await tester.pumpAndSettle();

    expect(repository.saved, isEmpty);
    expect(find.text(StringsFa.customProviderNameRequired), findsOneWidget);
  });
}
