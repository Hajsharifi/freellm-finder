import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/capability_probe.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

import 'fake_http_client_adapter.dart';

/// Answers every capability of an OpenAI-compatible endpoint.
ResponseBody _answerEverything(RequestOptions options, String body) {
  final request = jsonDecode(body) as Map<String, dynamic>;

  if (request['stream'] == true) {
    return textResponse(
      'data: {"choices":[{"delta":{"content":"pi"}}]}\n\n'
      'data: [DONE]\n\n',
      200,
    );
  }

  if (request['tools'] != null) {
    return jsonResponse(<String, dynamic>{
      'choices': <dynamic>[
        <String, dynamic>{
          'message': <String, dynamic>{
            'content': null,
            'tool_calls': <dynamic>[
              <String, dynamic>{
                'id': 'call_1',
                'type': 'function',
                'function': <String, dynamic>{
                  'name': 'get_weather',
                  'arguments': '{"city":"Tehran"}',
                },
              },
            ],
          },
        },
      ],
    }, 200);
  }

  final messages = request['messages'] as List<dynamic>;
  final hasSystem = messages.any(
    (message) => (message as Map<String, dynamic>)['role'] == 'system',
  );

  return jsonResponse(<String, dynamic>{
    'choices': <dynamic>[
      <String, dynamic>{
        'message': <String, dynamic>{
          'content': hasSystem ? '4' : '{"ok":true}',
        },
      },
    ],
  }, 200);
}

Future<List<CapabilityResult>> _probe(
  FakeHttpClientAdapter fake, {
  ProviderProtocol protocol = ProviderProtocol.openAi,
  String baseUrl = 'https://api.example.com/v1',
  String modelId = 'model-a',
  String apiKey = 'sk-test',
}) {
  return CapabilityProbe(dio: dioWith(fake)).probeAll(
    baseUrl: baseUrl,
    modelId: modelId,
    auth: ProbeAuth.bearer(apiKey),
    protocol: protocol,
  );
}

void main() {
  test('reports one result per capability', () async {
    final fake = FakeHttpClientAdapter(_answerEverything);

    final results = await _probe(fake);

    expect(results.map((result) => result.capability), Capability.values);
    for (final result in results) {
      expect(
        result.ok,
        isTrue,
        reason: '${result.capability.name}: ${result.detail}',
      );
    }
  });

  test('a capability the provider rejects is reported with a reason', () async {
    final fake = FakeHttpClientAdapter((options, body) {
      if (body.contains('response_format')) {
        return jsonResponse(<String, dynamic>{
          'error': <String, dynamic>{
            'message': 'response_format is not supported by this model',
          },
        }, 400);
      }
      return _answerEverything(options, body);
    });

    final results = await _probe(fake);

    final jsonMode = results
        .firstWhere((result) => result.capability == Capability.jsonMode);
    expect(jsonMode.ok, isFalse);
    expect(jsonMode.detail, isNotNull);
    expect(jsonMode.detail, isNotEmpty);
    expect(jsonMode.detail, contains('response_format'));

    // The other capabilities are unaffected by the rejected one.
    expect(
      results.firstWhere((result) => result.capability == Capability.text).ok,
      isTrue,
    );
  });

  test('a missing model is reported for every capability', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': <String, dynamic>{'message': 'no such model'},
      }, 404),
    );

    final results = await _probe(fake);

    expect(results, hasLength(Capability.values.length));
    for (final result in results) {
      expect(result.ok, isFalse);
      expect(result.detail, startsWith(StringsFa.probeModelNotFound));
    }
  });

  test('a network failure is reported instead of thrown', () async {
    final fake = FakeHttpClientAdapter((options, body) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'network down',
      );
    });

    final results = await _probe(fake);

    expect(results, hasLength(Capability.values.length));
    for (final result in results) {
      expect(result.ok, isFalse);
      expect(result.detail, StringsFa.capabilityNetworkError);
    }
  });

  test('a malformed answer is reported instead of thrown', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => textResponse('not json at all', 200),
    );

    final results = await _probe(fake);

    for (final result in results
        .where((result) => result.capability != Capability.streaming)) {
      expect(result.ok, isFalse);
      expect(result.detail, StringsFa.capabilityBadResponse);
    }

    final streaming = results
        .firstWhere((result) => result.capability == Capability.streaming);
    expect(streaming.ok, isFalse);
    expect(streaming.detail, StringsFa.capabilityNoStream);
  });

  test(
      'the Gemini endpoint carries the model in the URL and the key in the query',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'candidates': <dynamic>[]}, 200),
    );

    await _probe(
      fake,
      protocol: ProviderProtocol.gemini,
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      modelId: 'gemini-2.0-flash',
    );

    final first = fake.requests.first;
    expect(
      first.options.uri.path,
      '/v1beta/models/gemini-2.0-flash:generateContent',
    );
    expect(first.options.uri.queryParameters['key'], 'sk-test');

    final streaming = fake.requests.firstWhere(
      (request) => request.options.uri.queryParameters['alt'] == 'sse',
    );
    expect(streaming.options.uri.queryParameters['alt'], 'sse');
  });

  test('the API key never appears in a result', () async {
    const apiKey = 'sk-secret-value';
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': <String, dynamic>{
          'message': 'the key $apiKey was rejected',
        },
      }, 401),
    );

    final results = await _probe(fake, apiKey: apiKey);

    for (final result in results) {
      expect(result.detail ?? '', isNot(contains(apiKey)));
    }
  });

  test('a model that ignores the system instruction is reported', () async {
    final fake = FakeHttpClientAdapter((options, body) {
      final request = jsonDecode(body) as Map<String, dynamic>;
      final messages = request['messages'] as List<dynamic>;
      final hasSystem = messages.any(
        (message) => (message as Map<String, dynamic>)['role'] == 'system',
      );
      return jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{
              'content': hasSystem ? 'The answer is four.' : '4',
            },
          },
        ],
      }, 200);
    });

    final results = await _probe(fake);

    final systemPrompt = results.firstWhere(
      (result) => result.capability == Capability.systemPrompt,
    );
    expect(systemPrompt.ok, isFalse);
    expect(systemPrompt.detail, StringsFa.capabilityIgnoredSystem);
  });

  test(
      'a model that writes the answer in Persian digits follows the system instruction',
      () async {
    final fake = FakeHttpClientAdapter((options, body) {
      final request = jsonDecode(body) as Map<String, dynamic>;
      final messages = request['messages'] as List<dynamic>;
      final hasSystem = messages.any(
        (message) => (message as Map<String, dynamic>)['role'] == 'system',
      );
      return jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': hasSystem ? '۴' : '4'},
          },
        ],
      }, 200);
    });

    final results = await _probe(fake);

    final systemPrompt = results.firstWhere(
      (result) => result.capability == Capability.systemPrompt,
    );
    expect(systemPrompt.ok, isTrue);
  });

  test('a model that does not call the tool is reported', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': 'It is sunny.'},
          },
        ],
      }, 200),
    );

    final results = await _probe(fake);

    final tools =
        results.firstWhere((result) => result.capability == Capability.tools);
    expect(tools.ok, isFalse);
    expect(tools.detail, StringsFa.capabilityNoToolCall);
  });
}
