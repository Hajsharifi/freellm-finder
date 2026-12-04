import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/probe/cohere_v2_adapter.dart';
import 'package:freellm_finder/probe/gemini_native_adapter.dart';
import 'package:freellm_finder/probe/openai_chat_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import 'fake_http_client_adapter.dart';

void main() {
  group('OpenAI-compatible adapter', () {
    test('sends a chat completion request with bearer auth', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isTrue);
      expect(result.message, '✓ پاسخ دریافت شد');
      expect(result.latency, isA<Duration>());

      final request = fake.requests.single;
      expect(request.options.method, 'POST');
      expect(
        request.options.uri.toString(),
        'https://api.example.com/v1/chat/completions',
      );
      expect(_header(request, 'authorization'), 'Bearer sk-test-123');
      expect(_header(request, 'content-type'), contains('application/json'));

      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      expect(payload['model'], 'test/model');
      expect(payload['max_tokens'], 16);
      expect(payload['messages'], <dynamic>[
        <String, dynamic>{'role': 'user', 'content': 'ping'},
      ]);
    });

    test('maps 401 to an invalid-key message without leaking the key',
        () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(
          <String, dynamic>{'error': 'bad key sk-test-123'},
          401,
        ),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('کلید نامعتبر'));
      expect(result.message, isNot(contains('sk-test-123')));
      expect(result.httpStatus, 401);
      expect(
        result.endpoint,
        'https://api.example.com/v1/chat/completions',
      );
      expect(result.technicalDetail, contains('bad key'));
    });

    test('maps 429 to a rate-limit message', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'slow down'}, 429),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('محدودیت نرخ'));
    });

    test('maps a timeout to a timeout message', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        ),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('زمان پاسخ'));
    });

    test('includes the OS error code for DNS failures', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException(
            'Failed host lookup',
            osError: OSError('No address associated with hostname', 7),
          ),
        ),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.technicalDetail, contains('Failed host lookup'));
      expect(result.technicalDetail, contains('7'));
      expect(result.technicalDetail, isNot(contains('sk-test-123')));
    });

    test('maps a real request timeout to a timeout message', () async {
      final fake = FakeHttpClientAdapter((options, body) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return jsonResponse(<String, dynamic>{}, 200);
      });
      final adapter = OpenAiChatAdapter(
        dio: dioWith(fake),
        timeout: const Duration(milliseconds: 20),
      );

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('زمان پاسخ'));
    });

    test('maps a malformed 200 response to an invalid-response message',
        () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async => textResponse('<html>not json</html>', 200),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('پاسخ نامعتبر'));
    });

    test('maps other status codes to a generic message with the code',
        () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'error': 'boom'}, 500),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('500'));
    });

    test('sends no auth header when the endpoint needs no key', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'http://192.168.1.10:11434/v1',
        modelId: 'llama3.2',
        auth: const ProbeAuth.none(),
      );

      expect(result.ok, isTrue);
      expect(_header(fake.requests.single, 'authorization'), isNull);
    });

    test('sends a custom auth header', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
      );
      final adapter = OpenAiChatAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.example.com/v1',
        modelId: 'test/model',
        auth: ProbeAuth.header('x-api-key', 'sk-test-123'),
      );

      expect(result.ok, isTrue);
      expect(_header(fake.requests.single, 'x-api-key'), 'sk-test-123');
      expect(_header(fake.requests.single, 'authorization'), isNull);
    });
  });

  group('Gemini native adapter', () {
    test('sends the key in the query string and the native body', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'candidates': <dynamic>[]}, 200),
      );
      final adapter = GeminiNativeAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        modelId: 'gemini-2.0-flash',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isTrue);

      final request = fake.requests.single;
      expect(request.options.method, 'POST');
      expect(
        request.options.uri.path,
        '/v1beta/models/gemini-2.0-flash:generateContent',
      );
      expect(request.options.uri.queryParameters['key'], 'sk-test-123');
      expect(_header(request, 'authorization'), isNull);

      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      expect(payload['contents'], <dynamic>[
        <String, dynamic>{
          'parts': <dynamic>[
            <String, dynamic>{'text': 'ping'},
          ],
        },
      ]);
      expect(
        (payload['generationConfig']
            as Map<String, dynamic>)['maxOutputTokens'],
        16,
      );
    });

    test('does not leak the key when the request times out', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      final adapter = GeminiNativeAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        modelId: 'gemini-2.0-flash',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('زمان پاسخ'));
      expect(result.message, isNot(contains('sk-test-123')));
      expect(result.endpoint, isNot(contains('sk-test-123')));
      expect(result.endpoint, contains('generateContent'));
    });

    test('omits the key query parameter for anonymous Gemini auth', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async =>
            jsonResponse(<String, dynamic>{'candidates': <dynamic>[]}, 200),
      );
      final adapter = GeminiNativeAdapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        modelId: 'gemini-2.0-flash',
        auth: const ProbeAuth.none(),
      );

      expect(result.ok, isTrue);
      expect(fake.requests.single.options.uri.queryParameters, isEmpty);
    });
  });

  group('Cohere v2 adapter', () {
    test('sends a v2 chat request with bearer auth', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(
            <String, dynamic>{'message': <String, dynamic>{}}, 200),
      );
      final adapter = CohereV2Adapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.cohere.com/v2',
        modelId: 'command-r',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isTrue);

      final request = fake.requests.single;
      expect(request.options.method, 'POST');
      expect(
        request.options.uri.toString(),
        'https://api.cohere.com/v2/chat',
      );
      expect(_header(request, 'authorization'), 'Bearer sk-test-123');

      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      expect(payload['model'], 'command-r');
      expect(payload['max_tokens'], 16);
      expect(payload['messages'], <dynamic>[
        <String, dynamic>{'role': 'user', 'content': 'ping'},
      ]);
    });

    test('maps 401 without leaking the key', () async {
      final fake = FakeHttpClientAdapter(
        (options, body) async => jsonResponse(
          <String, dynamic>{'error': 'bad key sk-test-123'},
          401,
        ),
      );
      final adapter = CohereV2Adapter(dio: dioWith(fake));

      final result = await adapter.probe(
        baseUrl: 'https://api.cohere.com/v2',
        modelId: 'command-r',
        auth: ProbeAuth.bearer('sk-test-123'),
      );

      expect(result.ok, isFalse);
      expect(result.message, contains('کلید نامعتبر'));
      expect(result.message, isNot(contains('sk-test-123')));
    });
  });
}

String? _header(RecordedProbeRequest request, String name) {
  for (final entry in request.options.headers.entries) {
    if (entry.key.toLowerCase() == name) {
      return entry.value?.toString();
    }
  }
  return null;
}
