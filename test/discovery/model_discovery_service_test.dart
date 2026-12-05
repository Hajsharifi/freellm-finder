import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import '../probe/fake_http_client_adapter.dart';

ProviderInfo _provider({
  required String slug,
  required String baseUrl,
  List<String> protocols = const <String>[],
  String? apiFormat,
  bool isCustom = false,
  List<String> modelIds = const <String>[],
}) {
  return ProviderInfo(
    slug: slug,
    name: slug,
    baseUrl: baseUrl,
    status: 'Operational',
    freeModelsCount: 0,
    verifiedProtocols: protocols,
    apiFormat: apiFormat,
    isCustom: isCustom,
    modelIds: modelIds,
  );
}

void main() {
  test('OpenAI discovery parses IDs and filters non-chat models', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': 'gpt-4o'},
          <String, dynamic>{'id': 'text-embedding-3-small'},
          <String, dynamic>{'id': 'whisper-1'},
          <String, dynamic>{'id': 'gpt-4o-mini'},
        ],
      }, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isTrue);
    expect(result.models.map((model) => model.id), ['gpt-4o', 'gpt-4o-mini']);

    final request = fake.requests.single;
    expect(request.options.method, 'GET');
    expect(request.options.uri.toString(), 'https://api.openai.com/v1/models');
    expect(request.options.headers['Authorization'], 'Bearer sk-test');
  });

  test('Gemini discovery strips the models/ prefix and filters by method',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'models': <dynamic>[
          <String, dynamic>{
            'name': 'models/gemini-2.0-flash',
            'supportedGenerationMethods': <String>['generateContent'],
          },
          <String, dynamic>{
            'name': 'models/text-embedding-004',
            'supportedGenerationMethods': <String>['embedContent'],
          },
        ],
      }, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(
        slug: 'google-gemini',
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      ),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isTrue);
    expect(result.models.map((model) => model.id), ['gemini-2.0-flash']);
    expect(
      fake.requests.single.options.uri.queryParameters['key'],
      'sk-test',
    );
  });

  test('the technical detail of a failed discovery never contains the key',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error':
            'invalid key sk-test (https://api.openai.com/v1/models?key=sk-test)',
      }, 401),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains('sk-test')));
    expect(result.technicalDetail, contains('***'));
  });

  test('a key with a quote is redacted in its JSON-escaped form', () async {
    // The response body is JSON encoded, so the key shows up with its quote
    // escaped: the raw key does not match it any more.
    const key = r'pa$$"word';
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': 'invalid key $key',
      }, 401),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer(key),
    );

    expect(result.ok, isFalse);
    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains(r'pa$$')));
    expect(result.technicalDetail, contains('***'));
  });

  test('a key with a backslash is redacted in its JSON-escaped form', () async {
    const key = r'back\slash';
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': 'invalid key $key',
      }, 401),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer(key),
    );

    expect(result.ok, isFalse);
    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains(r'back')));
    expect(result.technicalDetail, contains('***'));
  });

  test('Cohere discovery filters by the chat endpoint', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'models': <dynamic>[
          <String, dynamic>{
            'name': 'command-r',
            'endpoints': <String>['chat'],
          },
          <String, dynamic>{
            'name': 'embed-english-v3.0',
            'endpoints': <String>['embed'],
          },
        ],
      }, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'cohere', baseUrl: 'https://api.cohere.com/v2'),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isTrue);
    expect(result.models.map((model) => model.id), ['command-r']);
  });

  test('401 maps to an invalid-key error', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'bad key'}, 401),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.httpStatus, 401);
    expect(result.error, contains('کلید نامعتبر'));
  });

  test('404 maps to a no-endpoint error', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'not found'}, 404),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(slug: 'openai', baseUrl: 'https://api.openai.com/v1'),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.error, contains('endpoint'));
  });

  test('manual model IDs skip the network request', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{}, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(
        slug: 'custom-ollama',
        baseUrl: 'http://192.168.1.10:11434/v1',
        isCustom: true,
        modelIds: const <String>['llama3.2', 'qwen2.5'],
      ),
      const ProbeAuth.none(),
    );

    expect(result.ok, isTrue);
    expect(result.models.map((model) => model.id), <String>[
      'llama3.2',
      'qwen2.5',
    ]);
    expect(fake.requests, isEmpty);
  });

  test('an explicit api format selects the endpoint', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'models': <dynamic>[
          <String, dynamic>{'name': 'command-r'},
        ],
      }, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(
        slug: 'custom-mystery',
        baseUrl: 'https://api.example.com/v2',
        apiFormat: 'Cohere v2',
      ),
      ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isTrue);
    expect(result.models.map((model) => model.id), <String>['command-r']);
    expect(
      fake.requests.single.options.uri.toString(),
      'https://api.example.com/v2/models',
    );
  });

  test('anonymous discovery sends no auth header', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': 'llama3.2'},
        ],
      }, 200),
    );
    final service = ModelDiscoveryService(dio: dioWith(fake));

    final result = await service.discover(
      _provider(
        slug: 'custom-ollama',
        baseUrl: 'http://192.168.1.10:11434/v1',
        isCustom: true,
      ),
      const ProbeAuth.none(),
    );

    expect(result.ok, isTrue);
    expect(fake.requests.single.options.headers.containsKey('Authorization'),
        isFalse);
  });
}
