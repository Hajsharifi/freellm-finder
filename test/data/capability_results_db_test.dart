import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/capability.dart';

import '../support/sqlite_test_config.dart';

const String _rowId = '/models/openrouter/model-a';

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('stores and reads a capability result row', () async {
    await db.into(db.capabilityResults).insert(
          CapabilityResultsCompanion.insert(
            rowId: _rowId,
            capability: 'text',
            ok: true,
            probedAt: DateTime.utc(2026, 12, 7),
            detail: const Value<String?>(null),
          ),
        );

    final rows = await db.select(db.capabilityResults).get();

    expect(rows, hasLength(1));
    expect(rows.single.rowId, _rowId);
    expect(rows.single.capability, 'text');
    expect(rows.single.ok, isTrue);
    expect(rows.single.detail, isNull);
  });

  test('a model and a capability cannot be stored twice', () async {
    await db.into(db.capabilityResults).insert(
          CapabilityResultsCompanion.insert(
            rowId: _rowId,
            capability: 'text',
            ok: true,
            probedAt: DateTime.utc(2026, 12, 7),
          ),
        );

    await db.into(db.capabilityResults).insertOnConflictUpdate(
          CapabilityResultsCompanion.insert(
            rowId: _rowId,
            capability: 'text',
            ok: false,
            probedAt: DateTime.utc(2026, 12, 8),
            detail: const Value<String>('پاسخ خالی بود'),
          ),
        );

    final rows = await db.select(db.capabilityResults).get();

    expect(rows, hasLength(1));
    expect(rows.single.ok, isFalse);
    expect(rows.single.detail, 'پاسخ خالی بود');
  });

  test('replaces the previous results of a model', () async {
    await db.replaceCapabilityResults(_rowId, const <CapabilityResult>[
      CapabilityResult(capability: Capability.text, ok: true),
    ]);

    await db.replaceCapabilityResults(_rowId, const <CapabilityResult>[
      CapabilityResult(capability: Capability.text, ok: false, detail: 'خالی'),
      CapabilityResult(capability: Capability.vision, ok: true),
    ]);

    final rows = await db.capabilityResultsFor(_rowId);

    expect(rows, hasLength(2));
    expect(
      rows.firstWhere((row) => row.capability == 'text').ok,
      isFalse,
    );
    expect(
      rows.firstWhere((row) => row.capability == 'vision').ok,
      isTrue,
    );
  });

  test('the results of one model do not touch the results of another',
      () async {
    await db.replaceCapabilityResults(_rowId, const <CapabilityResult>[
      CapabilityResult(capability: Capability.text, ok: true),
    ]);
    await db.replaceCapabilityResults(
        '/models/openrouter/model-b', const <CapabilityResult>[
      CapabilityResult(capability: Capability.text, ok: false),
    ]);

    expect(await db.capabilityResultsFor(_rowId), hasLength(1));
    expect(
      (await db.capabilityResultsFor(_rowId)).single.ok,
      isTrue,
    );
    expect(
      (await db.capabilityResultsFor('/models/openrouter/model-b')).single.ok,
      isFalse,
    );
  });

  test('the schema upgrades from version 7 and keeps the old rows', () async {
    final file = File(
      '${Directory.systemTemp.path}/freellm-capability-migration-${DateTime.now().microsecondsSinceEpoch}.sqlite',
    );
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    // Build a version 7 database: the current schema without the new table.
    final old = AppDatabase(NativeDatabase(file));
    await old.into(old.models).insert(
          ModelsCompanion.insert(
            rowId: _rowId,
            providerSlug: 'openrouter',
            providerName: 'OpenRouter',
            displayName: 'Model A',
            detailPath: _rowId,
            modalities: '["text"]',
            noCreditCard: true,
            verified: true,
            free: true,
            statusText: 'Online',
          ),
        );
    await old.customStatement('DROP TABLE capability_results');
    await old.customStatement('ALTER TABLE live_models DROP COLUMN pick_order');
    await old.customStatement('PRAGMA user_version = 7');
    await old.close();

    // Reopening it runs the 7 to 8 migration.
    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(await upgraded.capabilityResultsFor(_rowId), isEmpty);
    final models = await upgraded.select(upgraded.models).get();
    expect(models, hasLength(1));
    expect(models.single.displayName, 'Model A');
  });

  test('the schema version is 10', () {
    expect(db.schemaVersion, 10);
  });
}
