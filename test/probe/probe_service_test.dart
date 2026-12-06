import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/cohere_v2_adapter.dart';
import 'package:freellm_finder/probe/gemini_native_adapter.dart';
import 'package:freellm_finder/probe/openai_chat_adapter.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_service.dart';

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

  FreeModel model({
    String providerSlug = 'openrouter',
    String rowId = 'row-1',
  }) {
    return FreeModel(
      rowId: rowId,
      providerSlug: providerSlug,
      providerName: 'Test Provider',
      displayName: 'Test Model',
      detailPath: '/models/$providerSlug/test-model',
      modalities: const <String>{'text'},
      noCreditCard: true,
      verified: true,
      free: true,
      statusText: 'Online',
    );
  }

  ModelDetail detail({
    String modelId = 'test/model',
    String baseUrl = 'https://api.example.com/v1',
    String apiFormat = 'OpenAI Chat Completions',
  }) {
    return ModelDetail(
      modelId: modelId,
      baseUrl: baseUrl,
      apiFormat: apiFormat,
    );
  }

  ProbeService serviceWith(FakeHttpClientAdapter fake) {
    return ProbeService(dio: dioWith(fake), db: db, keys: keys);
  }

  group('adapterFor', () {
    test('selects the OpenAI-compatible adapter by default', () {
      expect(
        ProbeService.adapterFor('OpenAI Chat Completions', 'openrouter'),
        isA<OpenAiChatAdapter>(),
      );
    });

    test('returns null for providers that cannot be probed', () {
      expect(
        ProbeService.adapterFor(
          'OpenAI Chat Completions',
          'cloudflare-workers-ai',
        ),
        isNull,
      );
      expect(
        ProbeService.adapterFor('OpenAI Chat Completions', 'aion-labs'),
        isNull,
      );
    });

    test('selects the Gemini adapter from the format or provider slug', () {
      expect(
        ProbeService.adapterFor('Gemini generateContent', 'some-provider'),
        isA<GeminiNativeAdapter>(),
      );
      expect(
        ProbeService.adapterFor('generateContent', 'some-provider'),
        isA<GeminiNativeAdapter>(),
      );
      expect(
        ProbeService.adapterFor('', 'google-gemini'),
        isA<GeminiNativeAdapter>(),
      );
    });

    test('an explicit format wins over the provider slug', () {
      expect(
        ProbeService.adapterFor('OpenAI Chat Completions', 'google-gemini'),
        isA<OpenAiChatAdapter>(),
      );
    });

    test('blocked providers stay blocked even with a Gemini format', () {
      expect(
        ProbeService.adapterFor(
            'Gemini generateContent', 'cloudflare-workers-ai'),
        isNull,
      );
    });

    test('selects the Cohere adapter from the format or provider slug', () {
      expect(
        ProbeService.adapterFor('Cohere v2', 'some-provider'),
        isA<CohereV2Adapter>(),
      );
      expect(
        ProbeService.adapterFor('', 'cohere'),
        isA<CohereV2Adapter>(),
      );
    });
  });

  group('runProbe', () {
    test('records a successful probe in the database', () async {
      await keys.save('openrouter', 'sk-test-123');
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
      );

      final result = await serviceWith(fake).runProbe(model(), detail());

      expect(result.ok, isTrue);
      expect(result.message, '✓ پاسخ دریافت شد');

      final rows = await db.select(db.probes).get();
      expect(rows, hasLength(1));
      expect(rows.single.rowId, 'row-1');
      expect(rows.single.ok, isTrue);
      expect(rows.single.message, '✓ پاسخ دریافت شد');
      expect(rows.single.latencyMs, greaterThanOrEqualTo(0));
      expect(rows.single.probedAt, isNotNull);
    });

    test('returns a missing-key message when no key is stored', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(<String, dynamic>{}, 200),
      );

      final result = await serviceWith(fake).runProbe(model(), detail());

      expect(result.ok, isFalse);
      expect(result.message, 'کلید API ثبت نشده است');
      expect(fake.requests, isEmpty);
    });

    test('returns an unsupported message for blocked providers', () async {
      await keys.save('cloudflare-workers-ai', 'sk-test-123');
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(<String, dynamic>{}, 200),
      );

      final result = await serviceWith(fake).runProbe(
        model(providerSlug: 'cloudflare-workers-ai'),
        detail(),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('پشتیبانی نمی‌شود'));
      expect(fake.requests, isEmpty);
    });

    test('records failed probes in the database', () async {
      await keys.save('openrouter', 'sk-test-123');
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'bad'}, 401),
      );

      final result = await serviceWith(fake).runProbe(model(), detail());

      expect(result.ok, isFalse);
      final rows = await db.select(db.probes).get();
      expect(rows.single.ok, isFalse);
      expect(rows.single.message, contains('کلید نامعتبر'));
    });

    test('never leaks the API key for any failure mode', () async {
      const key = 'sk-test-123';
      final scenarios = <String, FakeProbeHandler>{
        '401': (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'invalid $key'}, 401),
        '429': (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'rate limited $key'}, 429),
        '500': (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'boom $key'}, 500),
        'timeout': (options, body) => throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            ),
        'malformed': (options, body) async =>
            textResponse('<html>$key</html>', 200),
      };

      for (final entry in scenarios.entries) {
        await keys.save('openrouter', key);
        final fake = FakeHttpClientAdapter(entry.value);
        final service = serviceWith(fake);

        ProbeResult? result;
        Object? thrown;
        try {
          result = await service.runProbe(model(), detail());
        } catch (error) {
          thrown = error;
        }

        expect(thrown, isNull, reason: '${entry.key} should not throw');
        expect(result, isNotNull, reason: entry.key);
        expect(result!.ok, isFalse, reason: entry.key);
        expect(result.message, isNot(contains(key)), reason: entry.key);
        expect(
          result.technicalDetail ?? '',
          isNot(contains(key)),
          reason: '${entry.key} technicalDetail',
        );
        expect(
          result.endpoint ?? '',
          isNot(contains(key)),
          reason: '${entry.key} endpoint',
        );

        final rows = await db.select(db.probes).get();
        expect(rows.last.message, isNot(contains(key)), reason: entry.key);
        expect(
          rows.last.technicalDetail ?? '',
          isNot(contains(key)),
          reason: '${entry.key} stored technicalDetail',
        );
      }
    });

    test('never stores an opaque credential that the provider echoed',
        () async {
      // The provider can put a credential of its own into the answer — a
      // token of a previous session, or a key of another account. The app
      // does not know that token, but it must not keep it either.
      const echoed = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9tU1vW3xY5z';
      await keys.save('openrouter', 'sk-test-123');
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(
            <String, dynamic>{'error': 'token $echoed rejected'}, 401),
      );

      final result = await serviceWith(fake).runProbe(model(), detail());

      expect(result.technicalDetail ?? '', isNot(contains(echoed)));
      expect(result.technicalDetail, contains('***'));

      final rows = await db.select(db.probes).get();
      expect(rows.single.technicalDetail ?? '', isNot(contains(echoed)));
      expect(rows.single.technicalDetail, contains('***'));
    });

    test('a lower masking threshold masks a shorter echoed token', () async {
      const echoed = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9';
      await keys.save('openrouter', 'sk-test-123');
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(
            <String, dynamic>{'error': 'token $echoed rejected'}, 401),
      );

      final service = ProbeService(
        dio: dioWith(fake),
        db: db,
        keys: keys,
        minRedactionLength: 24,
      );

      final result = await service.runProbe(model(), detail());

      expect(result.technicalDetail ?? '', isNot(contains(echoed)));
      expect(result.technicalDetail, contains('***'));
    });

    test('never leaks a Gemini key that travels in the URL', () async {
      const key = 'sk-test-123';
      await keys.save('google-gemini', key);
      final fake = FakeHttpClientAdapter(
        (options, body) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );

      final result = await serviceWith(fake).runProbe(
        model(providerSlug: 'google-gemini'),
        detail(
          modelId: 'gemini-2.0-flash',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
          apiFormat: 'Gemini generateContent',
        ),
      );

      expect(result.ok, isFalse);
      expect(result.message, isNot(contains(key)));
      expect(result.endpoint ?? '', isNot(contains(key)));
      expect(result.technicalDetail ?? '', isNot(contains(key)));
    });
  });
}
