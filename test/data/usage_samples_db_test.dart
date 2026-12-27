import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/usage_samples.dart';
import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

import '../support/sqlite_test_config.dart';

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('records and reads a usage sample', () async {
    await db.recordUsageSample(
      providerSlug: 'openrouter',
      probedAt: DateTime.utc(2026, 12, 7, 9, 30),
      usage: const ProbeUsage(promptTokens: 11, completionTokens: 5),
    );

    final rows = await db.recentUsageSamples(limit: 10);

    expect(rows, hasLength(1));
    expect(rows.single.providerSlug, 'openrouter');
    expect(rows.single.promptTokens, 11);
    expect(rows.single.completionTokens, 5);
    expect(rows.single.totalTokens, 16);
  });

  test('the newest samples come first', () async {
    await db.recordUsageSample(
      providerSlug: 'a',
      probedAt: DateTime.utc(2026, 12, 5),
      usage: const ProbeUsage(promptTokens: 1),
    );
    await db.recordUsageSample(
      providerSlug: 'b',
      probedAt: DateTime.utc(2026, 12, 7),
      usage: const ProbeUsage(promptTokens: 2),
    );

    final rows = await db.recentUsageSamples(limit: 10);

    expect(rows.first.providerSlug, 'b');
    expect(rows.last.providerSlug, 'a');
  });

  test('a sample is written only when the provider reported tokens', () async {
    await db.recordUsageSample(
      providerSlug: 'a',
      probedAt: DateTime.utc(2026, 12, 5),
      usage: null,
    );

    expect(await db.recentUsageSamples(limit: 10), isEmpty);
  });

  test('a blank provider slug is refused', () async {
    await db.recordUsageSample(
      providerSlug: '  ',
      probedAt: DateTime.utc(2026, 12, 5),
      usage: const ProbeUsage(promptTokens: 1),
    );

    expect(await db.recentUsageSamples(limit: 10), isEmpty);
  });

  test('the samples map to the usage-sample rows the stats read', () async {
    await db.recordUsageSample(
      providerSlug: 'a',
      probedAt: DateTime.utc(2026, 12, 7, 10),
      usage: const ProbeUsage(promptTokens: 11, completionTokens: 5),
    );

    final samples = await db.recentUsageSamples(limit: 10);
    final summary = summarizeUsage(samples.map(usageSampleOfRow).toList());

    expect(summary.requests, 1);
    expect(summary.promptTokens, 11);
    expect(summary.completionTokens, 5);
    expect(summary.totalTokens, 16);
  });

  test('clearing the usage removes every row', () async {
    await db.recordUsageSample(
      providerSlug: 'a',
      probedAt: DateTime.utc(2026, 12, 5),
      usage: const ProbeUsage(promptTokens: 1),
    );

    await db.clearUsageSamples();

    expect(await db.recentUsageSamples(limit: 10), isEmpty);
  });

  test('the schema upgrades from version 8 and keeps the old rows', () async {
    final file = File(
      '${Directory.systemTemp.path}/freellm-usage-migration-${DateTime.now().microsecondsSinceEpoch}.sqlite',
    );
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    // Build a version 8 database: the current schema without the new table.
    final old = AppDatabase(NativeDatabase(file));
    await old.into(old.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/openrouter/model-a',
            ok: true,
            message: 'ok',
            latencyMs: 120,
            probedAt: DateTime.utc(2026, 12, 7),
          ),
        );
    await old.customStatement('DROP TABLE usage_samples');
    await old.customStatement('ALTER TABLE live_models DROP COLUMN pick_order');
    await old.customStatement('PRAGMA user_version = 8');
    await old.close();

    // Reopening it runs the 8 to 9 migration.
    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(await upgraded.recentUsageSamples(limit: 10), isEmpty);
    expect(await upgraded.select(upgraded.probes).get(), hasLength(1));
  });

  test('the schema version is 10', () {
    expect(db.schemaVersion, 10);
  });
}
