import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/features/compare/compare_screen.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

class _NoKeys implements KeyStore {
  @override
  Future<void> save(String slug, String key) async {}
  @override
  Future<String?> read(String slug) async => null;
  @override
  Future<void> delete(String slug) async {}
  @override
  Future<Set<String>> savedProviderSlugs() async => const <String>{};
  @override
  Future<Map<String, String>> exportAll() async => const <String, String>{};
}

FreeModel _model(
  String rowId, {
  String displayName = 'Model',
  int? score,
  int? contextTokens,
  bool noCreditCard = true,
  bool verified = false,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: 'openrouter',
    providerName: 'OpenRouter',
    displayName: displayName,
    detailPath: rowId,
    score: score,
    contextTokens: contextTokens,
    modalities: const <String>{'text'},
    noCreditCard: noCreditCard,
    verified: verified,
    free: true,
    releasedAt: null,
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot() => CatalogSnapshot(
      providers: const <ProviderInfo>[
        ProviderInfo(
          slug: 'openrouter',
          name: 'OpenRouter',
          status: 'online',
          freeModelsCount: 2,
          verifiedProtocols: ['openai'],
        ),
      ],
      models: [
        _model(
          '/models/openrouter/alpha',
          displayName: 'Alpha',
          score: 92,
          contextTokens: 128000,
        ),
        _model(
          '/models/openrouter/beta',
          displayName: 'Beta',
          score: 71,
          contextTokens: 8000,
          noCreditCard: false,
          verified: true,
        ),
      ],
      sourceUpdatedAt: null,
      isStale: false,
      staleReason: null,
    );

Future<ProviderContainer> _pump(WidgetTester tester, GoRouter router,
    {required CompareSelection selection}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
      keyStoreProvider.overrideWithValue(_NoKeys()),
      latestProbesProvider.overrideWith((ref) => Stream.value(const {})),
      newModelIdsProvider.overrideWith((ref) => Stream.value(const {})),
      favoritesProvider.overrideWith((ref) => Stream.value(const {})),
      updateInfoProvider.overrideWith((ref) async => null),
      externalUrlLauncherProvider.overrideWithValue((_) async => true),
    ],
  );
  addTearDown(container.dispose);
  container.read(compareSelectionProvider.notifier).state = selection;
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        locale: const Locale('fa'),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
  return container;
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('the compare screen asks for a second model when it has one',
      (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/compare',
          builder: (context, state) => const CompareScreen(),
        ),
      ],
    );

    // One model picked: the screen says what it needs.
    await _pump(
      tester,
      router,
      selection:
          const CompareSelection.empty().toggle('/models/openrouter/alpha'),
    );
    router.go('/compare');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(StringsFa.compareNeedsTwo), findsOneWidget);
  });

  testWidgets('two picked models are compared row by row', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/compare',
          builder: (context, state) => const CompareScreen(),
        ),
      ],
    );

    await _pump(
      tester,
      router,
      selection: const CompareSelection.empty()
          .toggle('/models/openrouter/alpha')
          .toggle('/models/openrouter/beta'),
    );
    router.go('/compare');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(StringsFa.compareTitle), findsOneWidget);
    // Both model names are the columns of the table.
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    // The card line reads the two models differently.
    expect(find.text(StringsFa.withCard), findsOneWidget);
    expect(find.text(StringsFa.withoutCard), findsOneWidget);
  });

  testWidgets('the compare screen says nothing is picked', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/compare',
          builder: (context, state) => const CompareScreen(),
        ),
      ],
    );

    await _pump(
      tester,
      router,
      selection: const CompareSelection.empty(),
    );
    router.go('/compare');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(StringsFa.compareEmpty), findsOneWidget);
  });
}
