import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/data_wipe.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_usage.dart';

import '../support/sqlite_test_config.dart';

class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> values = <String, String>{};

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);
}

class _ReadOnlyDeleteStorage implements SecureStorageAdapter {
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<String?> read(String key) async => 'sk-live';
  @override
  Future<void> delete(String key) async => throw StateError('cannot delete');
  @override
  Future<Map<String, String>> readAll() async =>
      <String, String>{'api_key_openrouter': 'sk-live'};
}

Future<void> _seed(AppDatabase db) async {
  await db.into(db.probes).insert(
        ProbesCompanion.insert(
          rowId: '/models/a/1',
          ok: true,
          message: 'ok',
          latencyMs: 10,
          probedAt: DateTime.utc(2026, 12, 7),
        ),
      );
  await db.into(db.liveModels).insert(
        LiveModelsCompanion.insert(
          providerSlug: 'a',
          modelId: 'm',
          ok: true,
          latencyMs: 10,
          probedAt: DateTime.utc(2026, 12, 7),
          codingRank: 50,
          rankSource: 'family',
        ),
      );
  await db.into(db.capabilityResults).insert(
        CapabilityResultsCompanion.insert(
          rowId: '/models/a/1',
          capability: 'text',
          ok: true,
          probedAt: DateTime.utc(2026, 12, 7),
        ),
      );
  await db.recordUsageSample(
    providerSlug: 'a',
    probedAt: DateTime.utc(2026, 12, 7),
    usage: const ProbeUsage(promptTokens: 3, completionTokens: 1),
  );
  await db.into(db.models).insert(
        ModelsCompanion.insert(
          rowId: '/models/a/1',
          providerSlug: 'a',
          providerName: 'A',
          displayName: 'M',
          detailPath: '/models/a/1',
          modalities: '["text"]',
          noCreditCard: true,
          verified: false,
          free: true,
          statusText: 'Online',
        ),
      );
  await db.into(db.providers).insert(
        ProvidersCompanion.insert(
          slug: 'a',
          name: 'A',
          status: 'online',
          freeModelsCount: 1,
          verifiedProtocols: '["openai"]',
        ),
      );
  await db.into(db.customProviders).insert(
        CustomProvidersCompanion.insert(
          slug: 'custom-ollama',
          name: 'Ollama',
          baseUrl: 'http://localhost:11434/v1',
          apiFormat: 'OpenAI Chat Completions',
          modelIds: '["m"]',
          requiresKey: const Value(false),
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  await db.replaceCapabilityResults('/models/a/1', const <CapabilityResult>[
    CapabilityResult(capability: Capability.text, ok: true),
  ]);
}

void main() {
  setUpAll(configureSqliteForTests);

  test('the preview counts every table', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seed(db);
    final storage = _MemoryStorage();
    storage.values['api_key_a'] = 'sk-a';
    final service = DataWipeService(db: db, keys: KeyStore(storage: storage));

    final report = await service.preview();

    expect(report.keys, 1);
    expect(report.probeRows, 1);
    expect(report.liveModels, 1);
    expect(report.capabilityResults, 1);
    expect(report.usageRows, 1);
    expect(report.models, 1);
    expect(report.providers, 1);
    expect(report.customProviders, 1);
    expect(report.total, 8);
    expect(report.isEmpty, isFalse);
  });

  test('the wipe removes every row and every key', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seed(db);
    final storage = _MemoryStorage()
      ..values.addAll(<String, String>{
        'api_key_a': 'sk-a',
        'api_key_b': 'sk-b',
        'unrelated': 'keep',
      });
    final service = DataWipeService(db: db, keys: KeyStore(storage: storage));

    final report = await service.run();

    expect(report.keys, 2);
    // Only the app's own keys are deleted: an entry the app never wrote is
    // not its to remove.
    expect(storage.values, <String, String>{'unrelated': 'keep'});
    expect(await db.select(db.probes).get(), isEmpty);
    expect(await db.select(db.liveModels).get(), isEmpty);
    expect(await db.select(db.capabilityResults).get(), isEmpty);
    expect(await db.select(db.usageSamples).get(), isEmpty);
    expect(await db.select(db.models).get(), isEmpty);
    expect(await db.select(db.providers).get(), isEmpty);
    expect(await db.select(db.customProviders).get(), isEmpty);
  });

  test('a wipe on an empty app deletes nothing', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final service = DataWipeService(
      db: db,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    final report = await service.run();

    expect(report.isEmpty, isTrue);
    expect(report.total, 0);
  });

  test('the preview says an empty app has nothing to delete', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final service = DataWipeService(
      db: db,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    expect(await service.preview(), const DataWipeReport());
  });

  test('the report is described for the confirmation', () {
    expect(
      describeWipe(const DataWipeReport()),
      'nothing',
    );
    expect(
      describeWipe(
        const DataWipeReport(keys: 2, probeRows: 3, models: 10),
      ),
      contains('2 keys'),
    );
    expect(
      describeWipe(const DataWipeReport(usageRows: 1)),
      contains('1 usage rows'),
    );
  });

  test('the wipe is idempotent', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seed(db);
    final storage = _MemoryStorage()..values['api_key_a'] = 'sk-a';
    final service = DataWipeService(db: db, keys: KeyStore(storage: storage));

    await service.run();
    final second = await service.run();

    expect(second.isEmpty, isTrue);
  });

  test('a key that cannot be deleted leaves the rest untouched', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seed(db);
    final service = DataWipeService(
      db: db,
      keys: KeyStore(storage: _ReadOnlyDeleteStorage()),
    );

    // The key deletion throws before the tables are touched, so nothing is
    // lost by a half-finished wipe.
    await expectLater(service.run(), throwsStateError);
    expect(await db.select(db.probes).get(), hasLength(1));
  });
}
