import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';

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

  test('stores and reads a custom provider row', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: '["llama3.2","qwen2.5"]',
            authHeader: const Value('x-api-key'),
            requiresKey: const Value(false),
            createdAt: DateTime.utc(2026, 12, 4),
          ),
        );

    final rows = await db.select(db.customProviders).get();

    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.slug, 'custom-ollama');
    expect(row.name, 'Ollama');
    expect(row.baseUrl, 'http://192.168.1.10:11434/v1');
    expect(row.apiFormat, 'OpenAI Chat Completions');
    expect(row.modelIds, '["llama3.2","qwen2.5"]');
    expect(row.authHeader, 'x-api-key');
    expect(row.requiresKey, isFalse);
  });

  test('updates and deletes a custom provider row', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: '[]',
            createdAt: DateTime.utc(2026, 12, 4),
          ),
        );

    await db.into(db.customProviders).insertOnConflictUpdate(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama Home',
            baseUrl: 'http://192.168.1.11:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: '["llama3.2"]',
            createdAt: DateTime.utc(2026, 12, 4),
          ),
        );

    final updated = await db.select(db.customProviders).get();
    expect(updated.single.name, 'Ollama Home');
    expect(updated.single.baseUrl, 'http://192.168.1.11:11434/v1');

    await (db.delete(db.customProviders)
          ..where((table) => table.slug.equals('custom-ollama')))
        .go();

    expect(await db.select(db.customProviders).get(), isEmpty);
  });

  test('the schema upgrades from version 6 and keeps the old rows', () async {
    final file = File(
      '${Directory.systemTemp.path}/freellm-migration-${DateTime.now().microsecondsSinceEpoch}.sqlite',
    );
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    // Build a version 6 database: the current schema without the new table.
    final old = AppDatabase(NativeDatabase(file));
    await old.into(old.models).insert(
          ModelsCompanion.insert(
            rowId: '/models/openrouter/model-a',
            providerSlug: 'openrouter',
            providerName: 'OpenRouter',
            displayName: 'Model A',
            detailPath: '/models/openrouter/model-a',
            modalities: '["text"]',
            noCreditCard: true,
            verified: true,
            free: true,
            statusText: 'Online',
          ),
        );
    await old.customStatement('DROP TABLE custom_providers');
    await old.customStatement('ALTER TABLE live_models DROP COLUMN pick_order');
    await old.customStatement('PRAGMA user_version = 6');
    await old.close();

    // Reopening it runs the 6 to 7 migration.
    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(await upgraded.select(upgraded.customProviders).get(), isEmpty);
    final models = await upgraded.select(upgraded.models).get();
    expect(models, hasLength(1));
    expect(models.single.displayName, 'Model A');
  });

  test('the schema version is 10', () {
    expect(db.schemaVersion, 10);
  });
}
