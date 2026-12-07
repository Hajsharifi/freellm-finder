import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

/// A key store with no keys, so the first-run guide and the dashboard are in
/// their empty state.
class _EmptyKeys implements KeyStore {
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

FreeModel _model(String rowId, {bool noCreditCard = true}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: 'openrouter',
    providerName: 'OpenRouter',
    displayName: 'Model $rowId',
    detailPath: rowId,
    modalities: const <String>{'text'},
    noCreditCard: noCreditCard,
    verified: false,
    free: true,
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot() => CatalogSnapshot(
      providers: const [],
      models: [_model('a', noCreditCard: false), _model('b')],
      sourceUpdatedAt: null,
      isStale: false,
      staleReason: null,
    );

Future<void> _pump(WidgetTester tester) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  // The catalogue rows sit below the dashboard, the change report and the
  // first-run guide: a tall viewport builds them all.
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        catalogProvider.overrideWith((ref) => Stream.value(_snapshot())),
        keyStoreProvider.overrideWithValue(_EmptyKeys()),
        latestProbesProvider.overrideWith((ref) => Stream.value(const {})),
        newModelIdsProvider.overrideWith((ref) => Stream.value(const {})),
        favoritesProvider.overrideWith((ref) => Stream.value(const {})),
        updateInfoProvider.overrideWith((ref) async => null),
        externalUrlLauncherProvider.overrideWithValue((_) async => true),
      ],
      child: const FreeLlmFinderApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('no chip is shown before a filter is active', (tester) async {
    await _pump(tester);

    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets('tapping a chip in the sheet shows the chip on the list',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.noCreditCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InputChip, StringsFa.noCreditCardShort),
        findsOneWidget);
  });

  testWidgets('tapping the chip itself removes the filter', (tester) async {
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.noCreditCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(InputChip, StringsFa.noCreditCardShort),
    );
    await tester.pumpAndSettle();

    // The row is gone and the model that needs a card is back.
    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Model a'), findsOneWidget);
  });

  testWidgets('the first-run guide is shown before a key is saved',
      (tester) async {
    await _pump(tester);

    expect(find.text(StringsFa.firstRunTitle), findsOneWidget);
    expect(find.text(StringsFa.firstRunStep1), findsOneWidget);
    expect(find.text(StringsFa.privacyNote), findsNWidgets(2));
  });

  testWidgets('the guide steps say what the app does, in order',
      (tester) async {
    await _pump(tester);

    expect(find.text(StringsFa.firstRunStep2), findsOneWidget);
    expect(find.text(StringsFa.firstRunStep3), findsOneWidget);
  });
}
