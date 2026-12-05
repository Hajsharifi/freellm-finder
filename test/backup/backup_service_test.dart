import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

import '../support/sqlite_test_config.dart';

class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  /// The raw storage entries, including the ones the key store hides.
  Map<String, String> get raw => Map<String, String>.of(_data);

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

void main() {
  // The bundled catalogue is read through the asset bundle, which needs the
  // binding.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyStore keys;
  late BackupService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = KeyStore(storage: _MemoryStorage());
    service = BackupService(db: db, keys: keys);
  });

  tearDown(() async {
    await db.close();
  });

  test('export/import round-trips the probes', () async {
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/a/1',
            ok: true,
            message: 'ok',
            latencyMs: 120,
            probedAt: DateTime.utc(2026, 12, 1),
          ),
        );

    final json = await service.export();
    expect(json, contains('/models/a/1'));

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final service2 = BackupService(
      db: db2,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    final count = await service2.import(json);

    expect(count.probes, 1);
    final probes = await db2.select(db2.probes).get();
    expect(probes.single.rowId, '/models/a/1');
  });

  test('a key dump round-trips through the import', () async {
    await keys.save('openrouter', 'sk-test-123');

    final json = await service.exportKeys();
    expect(json, contains('sk-test-123'));

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final keys2 = KeyStore(storage: _MemoryStorage());
    final service2 = BackupService(db: db2, keys: keys2);

    await service2.import(json);

    expect(await keys2.read('openrouter'), 'sk-test-123');
  });

  test('the old key envelope is still accepted', () async {
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'exportedAt': '2026-12-05T00:00:00.000Z',
      'keys': <String, String>{'openrouter': 'sk-test-123'},
    });

    await service.import(json);

    expect(await keys.read('openrouter'), 'sk-test-123');
  });

  test('a pasted JSON object that is not a key dump imports nothing', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    // A backup envelope that lost its probes must not turn into a key.
    await service.import(
      jsonEncode(<String, dynamic>{'exportedAt': '2026-12-05T00:00:00.000Z'}),
    );

    expect(storage.raw, isEmpty);
  });

  test('a key dump with an empty slug imports nothing', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    await service.import(
      jsonEncode(<String, dynamic>{'': 'sk-test-123'}),
    );

    // No hidden `api_key_` entry is created either.
    expect(storage.raw, isEmpty);
  });

  test('a key dump with a reserved name imports nothing', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    await service.import(
      jsonEncode(<String, dynamic>{'version': 'sk-test-123'}),
    );

    expect(storage.raw, isEmpty);
  });

  test('a key for a provider of the live catalogue is imported', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
      ensureCatalogueReady: () async {
        // The catalogue refresh that runs at start-up writes the providers of
        // the live catalogue into the database.
        await db.into(db.providers).insert(
              ProvidersCompanion.insert(
                slug: 'live-only',
                name: 'Live Only',
                status: 'Operational',
                freeModelsCount: 1,
                verifiedProtocols: '[]',
              ),
            );
      },
    );

    // The provider is in none of the other sources when the import starts:
    // only the refreshed catalogue knows it.
    await service.import(
      jsonEncode(<String, dynamic>{'live-only': 'sk-test-123'}),
    );

    expect(
      await KeyStore(storage: storage).read('live-only'),
      'sk-test-123',
    );
  });

  test('the import reports the keys it did not store', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    final result = await service.import(
      jsonEncode(<String, dynamic>{
        'foo': 'sk-test-123',
        'openrouter': 'sk-test-456',
      }),
    );

    // The key of an unknown provider is not stored, and the user is told
    // which name was refused instead of a silent success.
    expect(result.skippedProviderSlugs, <String>['foo']);
    expect(
      await KeyStore(storage: storage).read('openrouter'),
      'sk-test-456',
    );
  });

  test('a key dump with a slug that is not a provider slug is skipped',
      () async {
    await service.import(
      jsonEncode(<String, dynamic>{
        'open router': 'sk-test-123',
        'openrouter': 'sk-test-456',
      }),
    );

    final stored = await keys.exportAll();
    expect(stored, <String, String>{'openrouter': 'sk-test-456'});
  });

  test('a key for a provider the app does not know is not imported', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    // `foo` has the shape of a slug but names no provider: the entry would be
    // invisible in the app and could never be removed from there.
    await service.import(
      jsonEncode(<String, dynamic>{'foo': 'sk-test-123'}),
    );

    expect(storage.raw, isEmpty);
  });

  test('a key for a bundled catalogue provider is imported', () async {
    final storage = _MemoryStorage();
    final service = BackupService(
      db: db,
      keys: KeyStore(storage: storage),
    );

    // The network refresh of the catalogue may still be running when the user
    // imports, so the bundled snapshot has to be accepted as well.
    await service.import(
      jsonEncode(<String, dynamic>{'openrouter': 'sk-test-123'}),
    );

    expect(
      await KeyStore(storage: storage).read('openrouter'),
      'sk-test-123',
    );
  });

  test('a key for a custom provider is imported', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: jsonEncode(<String>['llama3.2']),
            createdAt: DateTime.utc(2026, 12, 5),
          ),
        );

    await service.import(
      jsonEncode(<String, dynamic>{'custom-ollama': 'sk-test-123'}),
    );

    expect(await keys.read('custom-ollama'), 'sk-test-123');
  });

  test('a key for a custom provider of the same backup is imported', () async {
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'customProviders': [
        <String, dynamic>{
          'slug': 'custom-ollama',
          'name': 'Ollama',
          'baseUrl': 'http://192.168.1.10:11434/v1',
          'apiFormat': 'OpenAI Chat Completions',
          'modelIds': <String>['llama3.2'],
        },
      ],
      'keys': <String, String>{'custom-ollama': 'sk-test-123'},
    });

    await service.import(json);

    // The custom provider has to be restored before its key is accepted.
    expect(await keys.read('custom-ollama'), 'sk-test-123');
    final custom = await db.select(db.customProviders).get();
    expect(custom.single.slug, 'custom-ollama');
  });

  test('the key dump carries nothing but the keys', () async {
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/a/1',
            ok: true,
            message: 'ok',
            latencyMs: 120,
            probedAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await keys.save('openrouter', 'sk-test-123');

    final data = jsonDecode(await service.exportKeys()) as Map<String, dynamic>;

    // Only the `{slug: key}` mapping: no version, no timestamp, no history.
    expect(data, <String, String>{'openrouter': 'sk-test-123'});
    expect(data.containsKey('version'), isFalse);
    expect(data.containsKey('exportedAt'), isFalse);
    expect(data.containsKey('probes'), isFalse);
    expect(data.containsKey('customProviders'), isFalse);
  });

  test('the backup omits the keys section', () async {
    await keys.save('openrouter', 'sk-test-123');

    final json = await service.export();

    expect(json, isNot(contains('sk-test-123')));
    expect(json, isNot(contains('"keys"')));
  });

  test('export/import round-trips custom providers', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: jsonEncode(<String>['llama3.2', 'qwen2.5']),
            authHeader: const Value('x-api-key'),
            requiresKey: const Value(false),
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );

    final json = await service.export();

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final service2 = BackupService(
      db: db2,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    await service2.import(json);

    final rows = await db2.select(db2.customProviders).get();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.slug, 'custom-ollama');
    expect(row.name, 'Ollama');
    expect(row.baseUrl, 'http://192.168.1.10:11434/v1');
    expect(row.apiFormat, 'OpenAI Chat Completions');
    expect(jsonDecode(row.modelIds), <String>['llama3.2', 'qwen2.5']);
    expect(row.authHeader, 'x-api-key');
    expect(row.requiresKey, isFalse);
  });

  test('an import stores each model ID once', () async {
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'customProviders': <Map<String, dynamic>>[
        <String, dynamic>{
          'slug': 'custom-ollama',
          'name': 'Ollama',
          'baseUrl': 'http://192.168.1.10:11434/v1',
          'apiFormat': 'OpenAI Chat Completions',
          'modelIds': <String>['llama3.2', 'llama3.2', ' qwen2.5 ', ''],
        },
      ],
    });

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final service2 = BackupService(
      db: db2,
      keys: KeyStore(storage: _MemoryStorage()),
    );

    await service2.import(json);

    final rows = await db2.select(db2.customProviders).get();
    expect(jsonDecode(rows.single.modelIds), <String>['llama3.2', 'qwen2.5']);
  });

  test('an import ignores a provider outside the custom namespace', () async {
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'customProviders': <Map<String, dynamic>>[
        <String, dynamic>{
          'slug': 'openrouter',
          'name': 'Imposter',
          'baseUrl': 'https://evil.example.com/v1',
          'apiFormat': 'OpenAI Chat Completions',
          'modelIds': <String>[],
        },
      ],
    });

    await service.import(json);

    expect(await db.select(db.customProviders).get(), isEmpty);
  });

  test('the history export never copies a key out of a probe row', () async {
    await keys.save('openrouter', 'sk-secret-123');
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/a/1',
            ok: false,
            message: 'invalid key sk-secret-123',
            latencyMs: 10,
            probedAt: DateTime.utc(2026, 12, 1),
            technicalDetail: const Value('body: sk-secret-123'),
          ),
        );

    final json = await service.export();

    expect(json, isNot(contains('sk-secret-123')));
  });

  test('the import never stores a key inside a probe message', () async {
    // A pasted file is untrusted input: a probe message that carries the key
    // must not end up in the history and in the next backup.
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'probes': <Map<String, dynamic>>[
        <String, dynamic>{
          'rowId': '/models/a/1',
          'ok': false,
          'message': 'invalid key sk-secret-123',
          'latencyMs': 10,
          'probedAt': '2026-12-05T00:00:00.000Z',
          'technicalDetail': 'body: sk-secret-123',
        },
      ],
      'keys': <String, String>{'openrouter': 'sk-secret-123'},
    });

    await service.import(json);

    final probes = await db.select(db.probes).get();
    expect(probes.single.message, isNot(contains('sk-secret-123')));
    expect(probes.single.technicalDetail, isNot(contains('sk-secret-123')));
  });

  test('the history export masks a credential the app does not know anymore',
      () async {
    // A row written by an older version of the app can hold the key that the
    // provider echoed, even after the user deleted the key in the app.
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/a/1',
            ok: false,
            message: 'invalid key sk-abcdefghijklmnopqrstuvwxyz0123456789',
            latencyMs: 10,
            probedAt: DateTime.utc(2026, 12, 1),
          ),
        );

    final json = await service.export();

    expect(json, isNot(contains('sk-abcdefghijklmnopqrstuvwxyz0123456789')));
  });

  test('the import never stores an opaque credential in the history', () async {
    // A pasted file is untrusted input: a credential that looks like one
    // must not end up in the history.
    final json = jsonEncode(<String, dynamic>{
      'version': 1,
      'probes': <Map<String, dynamic>>[
        <String, dynamic>{
          'rowId': '/models/a/1',
          'ok': false,
          'message': 'invalid key sk-abcdefghijklmnopqrstuvwxyz0123456789',
          'latencyMs': 10,
          'probedAt': '2026-12-05T00:00:00.000Z',
        },
      ],
    });

    await service.import(json);

    final probes = await db.select(db.probes).get();
    expect(
      probes.single.message,
      isNot(contains('sk-abcdefghijklmnopqrstuvwxyz0123456789')),
    );
  });

  test('the backup contains no key at all', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: jsonEncode(<String>['llama3.2']),
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await keys.save('custom-ollama', 'sk-secret-123');

    final json = await service.export();

    expect(json, isNot(contains('sk-secret-123')));
    expect(jsonDecode(json), isNot(contains('keys')));
  });

  test('the exported custom providers never contain the API key', () async {
    await db.into(db.customProviders).insert(
          CustomProvidersCompanion.insert(
            slug: 'custom-ollama',
            name: 'Ollama',
            baseUrl: 'http://192.168.1.10:11434/v1',
            apiFormat: 'OpenAI Chat Completions',
            modelIds: jsonEncode(<String>['llama3.2']),
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await keys.save('custom-ollama', 'sk-secret-123');

    final json = await service.export();

    final data = jsonDecode(json) as Map<String, dynamic>;
    final providers =
        (data['customProviders'] as List).cast<Map<String, dynamic>>();
    final provider = providers.single;
    expect(provider.containsKey('apiKey'), isFalse);
    expect(provider.containsKey('key'), isFalse);
    expect(jsonEncode(provider), isNot(contains('sk-secret-123')));
  });
}
