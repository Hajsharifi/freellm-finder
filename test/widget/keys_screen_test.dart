import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/features/keys/keys_screen.dart';
import 'package:freellm_finder/keys/biometric_gate.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// In-memory [KeyStore] used by the widget tests.
class FakeKeyStore implements KeyStore {
  FakeKeyStore([Map<String, String>? initial])
      : keys = <String, String>{...?initial};

  final Map<String, String> keys;

  @override
  Future<void> save(String providerSlug, String key) async {
    keys[providerSlug] = key;
  }

  @override
  Future<String?> read(String providerSlug) async => keys[providerSlug];

  @override
  Future<void> delete(String providerSlug) async {
    keys.remove(providerSlug);
  }

  @override
  Future<Set<String>> savedProviderSlugs() async => keys.keys.toSet();

  @override
  Future<Map<String, String>> exportAll() async => Map.of(keys);
}

CatalogSnapshot _snapshot() {
  return const CatalogSnapshot(
    providers: [
      ProviderInfo(
        slug: 'gemini',
        name: 'Gemini',
        apiKeyUrl: 'https://example.com/gemini/key',
        status: 'online',
        freeModelsCount: 2,
        verifiedProtocols: ['openai'],
      ),
      ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        status: 'online',
        freeModelsCount: 1,
        verifiedProtocols: ['openai'],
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

Widget _keysApp(
  FakeKeyStore store, {
  List<ProviderInfo> customProviders = const [],
}) {
  return ProviderScope(
    overrides: [
      catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
      customProvidersProvider.overrideWith(
        (ref) => Stream.value(customProviders),
      ),
      keyStoreProvider.overrideWithValue(store),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
      // The lock is closed on purpose in the app; these tests read the list,
      // so they start with it open. The lock itself is tested separately.
      keysLockedProvider.overrideWith((ref) => false),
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
      home: const KeysScreen(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// Finds a button of type [T] whose label contains [text].
///
/// `find.widgetWithText` matches the exact runtime type, which misses the
/// private `*WithIcon` subclasses created by `FilledButton.icon` and
/// `TextButton.icon`.
Finder _buttonWithText<T extends Widget>(String text) {
  return find
      .ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate((widget) => widget is T),
      )
      .first;
}

void main() {
  testWidgets('lists every provider from the catalog', (tester) async {
    await tester.pumpWidget(_keysApp(FakeKeyStore()));
    await tester.pumpAndSettle();

    expect(find.text('Gemini'), findsOneWidget);
    expect(find.text('OpenRouter'), findsOneWidget);
    expect(find.text(StringsFa.apiKey), findsNWidgets(2));
  });

  testWidgets('entering a key and saving marks the provider as saved',
      (tester) async {
    final store = FakeKeyStore();
    await tester.pumpWidget(_keysApp(store));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'sk-test-secret');
    await tester.tap(_buttonWithText<FilledButton>(StringsFa.save));
    await tester.pumpAndSettle();

    expect(store.keys['gemini'], 'sk-test-secret');
    expect(find.text(StringsFa.saved), findsOneWidget);
  });

  testWidgets('the stored key is never rendered as plain text', (tester) async {
    final store = FakeKeyStore();
    await tester.pumpWidget(_keysApp(store));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'sk-test-secret');
    await tester.tap(_buttonWithText<FilledButton>(StringsFa.save));
    await tester.pumpAndSettle();

    expect(find.text('sk-test-secret'), findsNothing);
    expect(find.textContaining('sk-test-secret'), findsNothing);
  });

  testWidgets('key fields are obscured', (tester) async {
    await tester.pumpWidget(_keysApp(FakeKeyStore()));
    await tester.pumpAndSettle();

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, isNotEmpty);
    expect(fields.every((field) => field.obscureText), isTrue);
  });

  testWidgets('deleting a saved key clears the saved indicator',
      (tester) async {
    final store = FakeKeyStore({'gemini': 'sk-test-secret'});
    await tester.pumpWidget(_keysApp(store));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.saved), findsOneWidget);

    await tester.tap(_buttonWithText<TextButton>(StringsFa.delete));
    await tester.pumpAndSettle();

    expect(store.keys.containsKey('gemini'), isFalse);
    expect(find.text(StringsFa.saved), findsNothing);
  });

  testWidgets('shows the api key link only when the provider has one',
      (tester) async {
    await tester.pumpWidget(_keysApp(FakeKeyStore()));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.getApiKey), findsOneWidget);
  });

  testWidgets('custom providers appear in the keys list', (tester) async {
    final store = FakeKeyStore();
    await tester.pumpWidget(
      _keysApp(store, customProviders: const [_custom]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ollama'), findsOneWidget);
    expect(find.text(StringsFa.customProviderStatus), findsOneWidget);

    // The custom provider has its own key field and no "get key" link.
    expect(find.text(StringsFa.apiKey), findsNWidgets(3));
    expect(find.text(StringsFa.getApiKey), findsOneWidget);
  });

  testWidgets('a key for a custom provider is stored under its own slug',
      (tester) async {
    final store = FakeKeyStore();
    await tester.pumpWidget(
      _keysApp(store, customProviders: const [_custom]),
    );
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('custom-ollama'));
    await tester.enterText(
      find.descendant(of: card, matching: find.byType(TextField)),
      'sk-custom-secret',
    );
    final saveButton = find.descendant(
      of: card,
      matching: find.text(StringsFa.save),
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(store.keys['custom-ollama'], 'sk-custom-secret');
    expect(find.text('sk-custom-secret'), findsNothing);
  });

  testWidgets('the bottom navigation opens the keys screen', (tester) async {
    final store = FakeKeyStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
          keyStoreProvider.overrideWithValue(store),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          keysLockedProvider.overrideWith((ref) => false),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.keysShort));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.apiKeys), findsOneWidget);
    expect(find.text('Gemini'), findsOneWidget);
  });

  testWidgets('the keys screen starts behind the biometric lock',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
          keyStoreProvider.overrideWithValue(FakeKeyStore()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          // The device has a biometric, so the lock is on and the list is
          // hidden until the check passes.
          biometricGateProvider.overrideWithValue(
            BiometricGate(
              availability: () async => true,
              prompt: () async => false,
            ),
          ),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.keysShort));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.biometricLock), findsOneWidget);
    expect(find.text('Gemini'), findsNothing);
  });

  testWidgets('a passing biometric check opens the list', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
          keyStoreProvider.overrideWithValue(FakeKeyStore()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          biometricGateProvider.overrideWithValue(
            BiometricGate(
              availability: () async => true,
              prompt: () async => true,
            ),
          ),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.keysShort));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.biometricLock), findsOneWidget);
    await tester.tap(find.text(StringsFa.biometricUnlock));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.biometricLock), findsNothing);
    expect(find.text('Gemini'), findsOneWidget);
  });

  testWidgets('a device without a biometric never locks the keys',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
          keyStoreProvider.overrideWithValue(FakeKeyStore()),
          externalUrlLauncherProvider.overrideWithValue((_) async => true),
          biometricGateProvider.overrideWithValue(
            BiometricGate(
              availability: () async => false,
              prompt: () async => false,
            ),
          ),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.keysShort));
    await tester.pumpAndSettle();

    // One tap answers the check, and a device with no biometric says yes to
    // it: nothing to check means nothing to lock.
    await tester.tap(find.text(StringsFa.biometricUnlock));
    await tester.pumpAndSettle();

    expect(find.text('Gemini'), findsOneWidget);
    expect(find.text(StringsFa.biometricLock), findsNothing);
  });
}
