import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/features/history/history_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

Future<void> _insertModel(
  AppDatabase db, {
  required String rowId,
  required String providerName,
  required String displayName,
}) {
  return db.into(db.models).insert(
        ModelsCompanion.insert(
          rowId: rowId,
          providerSlug: 'openrouter',
          providerName: providerName,
          displayName: displayName,
          detailPath: rowId,
          modalities: '["text"]',
          noCreditCard: true,
          verified: true,
          free: true,
          statusText: 'Online',
        ),
      );
}

Future<void> _insertProbe(
  AppDatabase db, {
  required String rowId,
  required bool ok,
  required String message,
  required int latencyMs,
  required DateTime probedAt,
}) {
  return db.into(db.probes).insert(
        ProbesCompanion.insert(
          rowId: rowId,
          ok: ok,
          message: message,
          latencyMs: latencyMs,
          probedAt: probedAt,
        ),
      );
}

Widget _app(AppDatabase db) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HistoryScreen(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// Unmounts the tree and lets Drift's stream-close timer fire.
///
/// Drift schedules a zero-duration timer when a query stream is cancelled;
/// without pumping past it the test framework reports a pending timer.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('renders probe rows with model names, icons and messages',
      (tester) async {
    await _insertModel(
      db,
      rowId: '/models/openrouter/model-a',
      providerName: 'OpenRouter',
      displayName: 'Model A',
    );
    await _insertModel(
      db,
      rowId: '/models/openrouter/model-b',
      providerName: 'OpenRouter',
      displayName: 'Model B',
    );
    await _insertProbe(
      db,
      rowId: '/models/openrouter/model-a',
      ok: true,
      message: StringsFa.probeSuccess,
      latencyMs: 2000,
      probedAt: DateTime(2026, 12, 1, 10, 30),
    );
    await _insertProbe(
      db,
      rowId: '/models/openrouter/model-b',
      ok: false,
      message: StringsFa.probeInvalidKey,
      latencyMs: 450,
      probedAt: DateTime(2026, 12, 2, 9, 15),
    );

    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text('Model A'), findsOneWidget);
    expect(find.text('Model B'), findsOneWidget);
    expect(find.text('OpenRouter'), findsNWidgets(2));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    expect(find.text(StringsFa.probeSuccess), findsOneWidget);
    expect(find.text(StringsFa.probeInvalidKey), findsOneWidget);
    expect(find.textContaining('۲ ثانیه'), findsOneWidget);
    expect(find.textContaining('۴۵۰ میلی‌ثانیه'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('a custom provider probe shows the model and provider name',
      (tester) async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: '["llama3.2"]',
            createdAt: DateTime.utc(2026, 12, 4),
          ),
        );
    await _insertProbe(
      db,
      rowId: 'custom:custom-ollama:llama3.2',
      ok: true,
      message: StringsFa.probeSuccess,
      latencyMs: 120,
      probedAt: DateTime(2026, 12, 4, 12, 0),
    );

    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text('llama3.2'), findsOneWidget);
    expect(find.text('Ollama'), findsOneWidget);
    expect(find.textContaining('custom:custom-ollama'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('shows the empty state when no probes exist', (tester) async {
    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.historyEmpty), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('the more menu opens the history screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          // Keep the home screen off the real catalog stream: its combined
          // Drift subscriptions do not cancel cleanly under fake async.
          catalogProvider.overrideWith(
            (ref) => Stream.value(
              const CatalogSnapshot(
                providers: [],
                models: [],
                sourceUpdatedAt: null,
                isStale: false,
                staleReason: null,
              ),
            ),
          ),
        ],
        child: const FreeLlmFinderApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(StringsFa.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.history));
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.history), findsOneWidget);
    expect(find.text(StringsFa.historyEmpty), findsOneWidget);

    await _unmount(tester);
  });
}
