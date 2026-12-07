import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/features/usage/usage_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

Future<void> _record(
  AppDatabase db, {
  required String providerSlug,
  required DateTime probedAt,
  int prompt = 0,
  int completion = 0,
}) {
  return db.recordUsageSample(
    providerSlug: providerSlug,
    probedAt: probedAt,
    usage: ProbeUsage(promptTokens: prompt, completionTokens: completion),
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
        home: UsageScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The page reads its numbers through a future provider: wait for the value
  // to land on the frame the tree already settled on.
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(configureSqliteForTests);

  testWidgets('the empty state explains where the numbers come from',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await _pump(tester, db);

    expect(find.text(StringsFa.usageEmpty), findsOneWidget);
    expect(find.text(StringsFa.usageEmptyHint), findsOneWidget);
  });

  testWidgets('the totals of the month are shown in Persian digits',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _record(
      db,
      providerSlug: 'openrouter',
      probedAt: DateTime.now().subtract(const Duration(days: 1)),
      prompt: 10,
      completion: 5,
    );
    await _record(
      db,
      providerSlug: 'gemini',
      probedAt: DateTime.now(),
      prompt: 2,
      completion: 1,
    );

    await _pump(tester, db);

    // Two requests, eighteen tokens, both written in Persian digits.
    expect(find.text('۲'), findsOneWidget);
    expect(find.text('۱۸'), findsOneWidget);
    expect(find.text('18'), findsNothing);
  });

  testWidgets('the day buckets show a quiet day as a dash', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _record(
      db,
      providerSlug: 'openrouter',
      probedAt: DateTime.now(),
      prompt: 1,
    );

    await _pump(tester, db);

    // The day view shows several days: the days with no activity are dashes.
    expect(find.text('—'), findsWidgets);
    expect(find.text(StringsFa.usageTokens), findsOneWidget);
  });

  testWidgets('the month view groups the same samples into one bucket',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _record(
      db,
      providerSlug: 'openrouter',
      probedAt: DateTime.now().subtract(const Duration(days: 3)),
      prompt: 4,
      completion: 2,
    );
    await _record(
      db,
      providerSlug: 'openrouter',
      probedAt: DateTime.now(),
      prompt: 4,
      completion: 2,
    );

    await _pump(tester, db);

    await tester.tap(find.text(StringsFa.usagePerMonth));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));

    // One bucket for the month: two requests, twelve tokens.
    expect(find.text('۲'), findsOneWidget);
    expect(find.text('۱۲'), findsOneWidget);
    expect(find.text(StringsFa.usagePerDay), findsOneWidget);
  });
}
