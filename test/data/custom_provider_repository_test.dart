import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

import '../support/sqlite_test_config.dart';

class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

/// Secure storage whose delete always fails.
class _FailingDeleteStorage implements SecureStorageAdapter {
  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> delete(String key) async =>
      throw StateError('secure storage is unavailable');

  @override
  Future<Map<String, String>> readAll() async => const <String, String>{};
}

/// Secure storage that holds its value but cannot write it back.
class _ReadOnlyStorage implements SecureStorageAdapter {
  _ReadOnlyStorage([Map<String, String>? initial])
      : _data = <String, String>{...?initial};

  final Map<String, String> _data;

  @override
  Future<void> write(String key, String value) async =>
      throw StateError('secure storage is unavailable');

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

/// Secure storage whose delete always fails but keeps its value.
class _DeleteFailsStorage implements SecureStorageAdapter {
  _DeleteFailsStorage(this._data);

  final Map<String, String> _data;

  /// The keys that were written back.
  final List<String> written = <String>[];

  @override
  Future<void> write(String key, String value) async {
    written.add(key);
    _data[key] = value;
  }

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async =>
      throw StateError('secure storage is unavailable');

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyStore keys;
  late CustomProviderRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = KeyStore(storage: _MemoryStorage());
    repository = CustomProviderRepository(db: db, keys: keys);
  });

  tearDown(() async {
    await db.close();
  });

  test('saving a custom provider emits it', () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2', 'qwen2.5'],
    );

    expect(stored.slug, 'custom-ollama');
    expect(stored.name, 'Ollama');
    expect(stored.baseUrl, 'http://192.168.1.10:11434/v1');
    expect(stored.apiFormat, 'OpenAI Chat Completions');
    expect(stored.modelIds, <String>['llama3.2', 'qwen2.5']);
    expect(stored.isCustom, isTrue);
    expect(stored.requiresKey, isTrue);
    expect(stored.authHeader, isNull);

    final emitted = await repository.watch().first;
    expect(emitted, hasLength(1));
    expect(emitted.single.slug, 'custom-ollama');
    expect(emitted.single.modelIds, <String>['llama3.2', 'qwen2.5']);
  });

  test('the slug is unique per name', () async {
    final first = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>[],
    );
    final second = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.11:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>[],
    );

    expect(first.slug, 'custom-ollama');
    expect(second.slug, 'custom-ollama-2');
  });

  test('updating a provider keeps its slug and creation time', () async {
    final created = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>[],
    );

    final updated = await repository.save(
      slug: created.slug,
      name: 'Ollama Home',
      baseUrl: 'http://192.168.1.11:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );

    expect(updated.slug, 'custom-ollama');
    expect(updated.name, 'Ollama Home');
    expect(updated.modelIds, <String>['llama3.2']);
    expect(await repository.watch().first, hasLength(1));
  });

  test('duplicate model IDs are stored once', () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2', 'llama3.2', ' qwen2.5 ', ''],
    );

    expect(stored.modelIds, <String>['llama3.2', 'qwen2.5']);
  });

  test('a failed database cleanup restores the key', () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );
    await keys.save(stored.slug, 'sk-test-123');
    await db.customStatement(
      'CREATE TRIGGER block_custom_provider_delete BEFORE DELETE ON '
      'custom_providers BEGIN SELECT RAISE(ABORT, \'blocked\'); END',
    );

    await expectLater(repository.delete(stored.slug), throwsA(anything));

    expect(await keys.read(stored.slug), 'sk-test-123');
    expect(await repository.watch().first, hasLength(1));
  });

  test('a failed key restore is reported', () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );
    await db.customStatement(
      'CREATE TRIGGER block_custom_provider_delete BEFORE DELETE ON '
      'custom_providers BEGIN SELECT RAISE(ABORT, \'blocked\'); END',
    );
    final failing = CustomProviderRepository(
      db: db,
      keys: KeyStore(
        storage: _ReadOnlyStorage(<String, String>{
          'api_key_${stored.slug}': 'sk-test-123',
        }),
      ),
    );

    await expectLater(
      failing.delete(stored.slug),
      throwsA(isA<CustomProviderKeyLostException>()),
    );
  });

  test('deleting removes the key, the live models and the probe history',
      () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );
    await keys.save(stored.slug, 'sk-test-123');
    await db.into(db.liveModels).insert(
          LiveModelsCompanion.insert(
            providerSlug: stored.slug,
            modelId: 'llama3.2',
            ok: true,
            latencyMs: 42,
            probedAt: DateTime.utc(2026, 12, 4),
            codingRank: 70,
            rankSource: 'family',
          ),
        );
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: 'custom:${stored.slug}:llama3.2',
            ok: true,
            message: 'ok',
            latencyMs: 42,
            probedAt: DateTime.utc(2026, 12, 4),
          ),
        );

    await repository.delete(stored.slug);

    expect(await repository.watch().first, isEmpty);
    expect(await keys.read(stored.slug), isNull);
    expect(await db.select(db.liveModels).get(), isEmpty);
    expect(await db.select(db.probes).get(), isEmpty);
  });

  test('a failed key deletion leaves the provider and its data in place',
      () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );
    final failing = CustomProviderRepository(
      db: db,
      keys: KeyStore(storage: _FailingDeleteStorage()),
    );

    await expectLater(failing.delete(stored.slug), throwsA(anything));

    expect(await repository.watch().first, hasLength(1));
  });

  test('a failed key deletion writes the key back', () async {
    final stored = await repository.save(
      name: 'Ollama',
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      modelIds: const <String>['llama3.2'],
    );
    final storage = _DeleteFailsStorage(<String, String>{
      'api_key_${stored.slug}': 'sk-test-123',
    });
    final failing = CustomProviderRepository(
      db: db,
      keys: KeyStore(storage: storage),
    );

    await expectLater(failing.delete(stored.slug), throwsA(anything));

    // The key was written back, so the credential is not lost.
    expect(storage.written, contains('api_key_${stored.slug}'));
    expect(
      await KeyStore(storage: storage).read(stored.slug),
      'sk-test-123',
    );
    expect(await repository.watch().first, hasLength(1));
  });

  test('a legacy row with duplicate model IDs is read once', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-legacy',
            name: 'Legacy',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: jsonEncode(
              const <String>['llama3.2', 'llama3.2', ' qwen2.5 ', ''],
            ),
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );

    final emitted = await repository.watch().first;

    expect(emitted.single.modelIds, <String>['llama3.2', 'qwen2.5']);
    expect(emitted.single.freeModelsCount, 2);
  });
}
