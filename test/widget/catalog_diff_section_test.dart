import 'dart:convert';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_diff.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/home/catalog_diff_section.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

const _alpha = FreeModel(
  rowId: '/models/alpha/m-1',
  providerSlug: 'alpha',
  providerName: 'Alpha',
  displayName: 'Alpha model',
  detailPath: '/models/alpha/m-1',
  modalities: <String>{'text'},
  noCreditCard: true,
  verified: false,
  free: true,
  statusText: 'Online',
);

const _beta = FreeModel(
  rowId: '/models/beta/m-2',
  providerSlug: 'beta',
  providerName: 'Beta',
  displayName: 'Beta model',
  detailPath: '/models/beta/m-2',
  modalities: <String>{'text'},
  noCreditCard: true,
  verified: false,
  free: true,
  statusText: 'Online',
);

Future<void> _insert(AppDatabase db, FreeModel model) {
  return db.into(db.models).insert(
        ModelsCompanion.insert(
          rowId: model.rowId,
          providerSlug: model.providerSlug,
          providerName: model.providerName,
          displayName: model.displayName,
          detailPath: model.detailPath,
          modalities: jsonEncode(model.modalities.toList()..sort()),
          noCreditCard: model.noCreditCard,
          verified: model.verified,
          free: model.free,
          statusText: model.statusText,
        ),
      );
}

/// Writes the "previous catalog" memory row the repository reads.
Future<void> _remember(AppDatabase db, List<FreeModel> models) {
  return db.into(db.meta).insertOnConflictUpdate(
        MetaCompanion.insert(
          key: 'previous_catalog',
          value: encodeCatalogMemory(models),
        ),
      );
}

Future<void> _pump(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const MaterialApp(
        locale: Locale('fa'),
        supportedLocales: [Locale('fa')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SingleChildScrollView(child: CatalogDiffSection()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The card reads the diff through a future provider: the value lands on a
  // later frame than the tree settles on.
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('the card asks for a refresh before the first comparison',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _insert(db, _alpha);

    await _pump(tester, db);

    expect(find.text(StringsFa.catalogChanges), findsOneWidget);
    expect(find.text(StringsFa.catalogNoPrevious), findsOneWidget);
    // No provider and model lines: there is nothing to compare with yet.
    expect(find.textContaining(_alpha.displayName), findsNothing);
  });

  testWidgets('the card lists the model that joined the catalogue',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _insert(db, _alpha);
    await _insert(db, _beta);
    await _remember(db, const [_alpha]);

    await _pump(tester, db);

    expect(find.textContaining(_alpha.displayName), findsNothing);
    expect(find.textContaining(_beta.displayName), findsOneWidget);
  });

  testWidgets('the card says the catalogue did not change', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _insert(db, _alpha);
    await _remember(db, const [_alpha]);

    await _pump(tester, db);

    expect(find.text(StringsFa.catalogNoChanges), findsOneWidget);
  });

  testWidgets('the card reports a score change on a model that stayed',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    const changedAlpha = FreeModel(
      rowId: '/models/alpha/m-1',
      providerSlug: 'alpha',
      providerName: 'Alpha',
      displayName: 'Alpha model',
      detailPath: '/models/alpha/m-1',
      modalities: <String>{'text', 'vision'},
      noCreditCard: true,
      verified: false,
      free: true,
      statusText: 'Online',
    );
    await _insert(db, changedAlpha);
    await _remember(db, const [_alpha]);

    await _pump(tester, db);

    expect(find.text(StringsFa.catalogNoChanges), findsNothing);
    expect(find.textContaining(_alpha.displayName), findsOneWidget);
  });

  testWidgets('a damaged memory row is a report of nothing, not a crash',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _insert(db, _alpha);
    await db.into(db.meta).insertOnConflictUpdate(
          MetaCompanion.insert(
            key: 'previous_catalog',
            value: 'not json at all',
          ),
        );

    await _pump(tester, db);

    expect(find.text(StringsFa.catalogChanges), findsOneWidget);
    expect(tester.takeException(), null);
  });
}
