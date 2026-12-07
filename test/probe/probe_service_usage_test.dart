import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_service.dart';
import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

import '../support/sqlite_test_config.dart';
import 'fake_http_client_adapter.dart';

/// Secure storage that reports the key it was given.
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

FreeModel _model() {
  return const FreeModel(
    rowId: '/models/openrouter/model-a',
    providerSlug: 'openrouter',
    providerName: 'OpenRouter',
    displayName: 'Model A',
    detailPath: '/models/openrouter/model-a',
    modalities: {'text'},
    noCreditCard: true,
    verified: false,
    free: true,
    statusText: 'Online',
  );
}

ModelDetail _detail() {
  return const ModelDetail(
    modelId: 'model-a',
    baseUrl: 'https://api.example.com/v1',
    apiFormat: 'OpenAI Chat Completions',
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyStore keys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = KeyStore(
        storage: _MemoryStorage()
          ..write('api_key_openrouter', 'sk-openrouter'));
  });

  tearDown(() async {
    await db.close();
  });

  test('the tokens of a successful probe are recorded', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[],
        'usage': <String, dynamic>{
          'prompt_tokens': 11,
          'completion_tokens': 5,
          'total_tokens': 16,
        },
      }, 200),
    );
    final service = ProbeService(
      dio: dioWith(fake),
      db: db,
      keys: keys,
    );

    final result = await service.runProbe(_model(), _detail());

    expect(result.ok, isTrue);
    expect(result.usage?.promptTokens, 11);
    expect(result.usage?.completionTokens, 5);
    expect(result.usage?.totalTokens, 16);

    final rows = await db.recentUsageSamples(limit: 10);
    expect(rows, hasLength(1));
    expect(rows.single.providerSlug, 'openrouter');
    expect(rows.single.promptTokens, 11);
    expect(rows.single.completionTokens, 5);
    expect(rows.single.totalTokens, 16);
  });

  test('a provider without a usage block records nothing', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
    );
    final service = ProbeService(
      dio: dioWith(fake),
      db: db,
      keys: keys,
    );

    await service.runProbe(_model(), _detail());

    expect(await db.recentUsageSamples(limit: 10), isEmpty);
  });

  test('a failed probe records nothing', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': 'no access',
        'usage': <String, dynamic>{
          'prompt_tokens': 11,
          'completion_tokens': 5,
        },
      }, 429),
    );
    final service = ProbeService(
      dio: dioWith(fake),
      db: db,
      keys: keys,
    );

    final result = await service.runProbe(_model(), _detail());

    expect(result.ok, isFalse);
    expect(await db.recentUsageSamples(limit: 10), isEmpty);
  });

  test('the recorded usage is read back from the database', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[],
        'usageMetadata': <String, dynamic>{
          'promptTokenCount': 4,
          'candidatesTokenCount': 2,
          'totalTokenCount': 6,
        },
      }, 200),
    );
    final service = ProbeService(
      dio: dioWith(fake),
      db: db,
      keys: keys,
    );

    await service.runProbe(_model(), _detail());

    final rows = await db.recentUsageSamples(limit: 10);
    final summary = summarizeUsage(
      rows
          .map((row) => UsageSample(
                providerSlug: row.providerSlug,
                probedAt: row.probedAt,
                usage: ProbeUsage(
                  promptTokens: row.promptTokens,
                  completionTokens: row.completionTokens,
                  totalTokens: row.totalTokens,
                ),
              ))
          .toList(),
    );

    expect(summary.requests, 1);
    expect(summary.totalTokens, 6);
  });
}
