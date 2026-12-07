import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/capability_probe.dart';
import 'package:freellm_finder/probe/capability_service.dart';

import '../support/sqlite_test_config.dart';
import 'fake_http_client_adapter.dart';

/// In-memory stand-in for the platform secure storage.
class _FakeSecureStorage implements SecureStorageAdapter {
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
  Future<Map<String, String>> readAll() async => Map<String, String>.of(values);
}

ProviderInfo _provider({String? authHeader, bool requiresKey = true}) {
  return ProviderInfo(
    slug: 'openrouter',
    name: 'OpenRouter',
    baseUrl: 'https://api.example.com/v1',
    status: 'Operational',
    freeModelsCount: 20,
    verifiedProtocols: const <String>[],
    isCustom: true,
    apiFormat: 'OpenAI Chat Completions',
    authHeader: authHeader,
    requiresKey: requiresKey,
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late _FakeSecureStorage storage;
  late KeyStore keys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = _FakeSecureStorage();
    keys = KeyStore(storage: storage);
  });

  tearDown(() async {
    await db.close();
  });

  CapabilityService serviceWith(FakeHttpClientAdapter fake) {
    return CapabilityService(
      probe: CapabilityProbe(dio: dioWith(fake)),
      db: db,
      keys: keys,
    );
  }

  test('stores the results of a run in the database', () async {
    await keys.save('openrouter', 'sk-test');
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': '4'},
          },
        ],
      }, 200),
    );

    await serviceWith(fake).run(
      rowId: '/models/openrouter/model-a',
      provider: _provider(),
      providerSlug: 'openrouter',
      baseUrl: 'https://api.example.com/v1',
      modelId: 'model-a',
      apiFormat: 'OpenAI Chat Completions',
    );

    final rows = await db.capabilityResultsFor('/models/openrouter/model-a');
    expect(rows, hasLength(Capability.values.length));
    expect(
      rows.firstWhere((row) => row.capability == 'text').ok,
      isTrue,
    );
  });

  test('reports a missing key without sending a request', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{}, 200),
    );

    final results = await serviceWith(fake).run(
      rowId: '/models/openrouter/model-a',
      provider: _provider(),
      providerSlug: 'openrouter',
      baseUrl: 'https://api.example.com/v1',
      modelId: 'model-a',
      apiFormat: 'OpenAI Chat Completions',
    );

    expect(fake.requests, isEmpty);
    expect(results, hasLength(Capability.values.length));
    for (final result in results) {
      expect(result.ok, isFalse);
      expect(result.detail, StringsFa.probeMissingKey);
    }

    final rows = await db.capabilityResultsFor('/models/openrouter/model-a');
    expect(rows, hasLength(Capability.values.length));
  });

  test('sends the stored key as a bearer token', () async {
    await keys.save('openrouter', 'sk-test');
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': '4'},
          },
        ],
      }, 200),
    );

    await serviceWith(fake).run(
      rowId: '/models/openrouter/model-a',
      provider: _provider(),
      providerSlug: 'openrouter',
      baseUrl: 'https://api.example.com/v1',
      modelId: 'model-a',
      apiFormat: 'OpenAI Chat Completions',
    );

    expect(fake.requests, isNotEmpty);
    expect(
      fake.requests.first.options.headers['Authorization'],
      'Bearer sk-test',
    );
  });

  test('sends the stored key in the custom header of the provider', () async {
    await keys.save('openrouter', 'sk-test');
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': '4'},
          },
        ],
      }, 200),
    );

    await serviceWith(fake).run(
      rowId: '/models/openrouter/model-a',
      provider: _provider(authHeader: 'x-api-key'),
      providerSlug: 'openrouter',
      baseUrl: 'https://api.example.com/v1',
      modelId: 'model-a',
      apiFormat: 'OpenAI Chat Completions',
    );

    expect(
      fake.requests.first.options.headers['x-api-key'],
      'sk-test',
    );
    expect(fake.requests.first.options.headers['Authorization'], isNull);
  });
}
