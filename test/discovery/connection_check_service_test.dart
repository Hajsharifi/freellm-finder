import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/discovery/connection_check_service.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import '../probe/fake_http_client_adapter.dart';

void main() {
  test('a working base URL returns the discovered models', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': 'llama3.2'},
          <String, dynamic>{'id': 'qwen2.5'},
        ],
      }, 200),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://api.example.com/v1',
      apiFormat: 'OpenAI Chat Completions',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.addressFound, isTrue);
    expect(result.suggestedBaseUrl, 'https://api.example.com/v1');
    expect(result.models, <String>['llama3.2', 'qwen2.5']);
    expect(result.httpStatus, 200);
    expect(result.message, contains('2'));
  });

  test('a missing v1 suffix is detected', () async {
    final fake = FakeHttpClientAdapter((options, body) async {
      if (options.uri.path == '/models') {
        return jsonResponse(<String, dynamic>{'error': 'not found'}, 404);
      }
      return jsonResponse(<String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': 'llama3.2'},
        ],
      }, 200);
    });

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://api.example.com',
      apiFormat: 'OpenAI Chat Completions',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.addressFound, isTrue);
    expect(result.suggestedBaseUrl, 'https://api.example.com/v1');
    expect(result.models, <String>['llama3.2']);
  });

  test('a 401 means the address is correct but the key is wrong', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'bad key'}, 401),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://api.example.com/v1',
      apiFormat: 'OpenAI Chat Completions',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.addressFound, isTrue);
    expect(result.httpStatus, 401);
    expect(result.message, contains('کلید نامعتبر'));
    expect(result.models, isEmpty);
  });

  test('a DNS failure is reported as a network error', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: const SocketException('Failed host lookup'),
      ),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://api.invalid/v1',
      apiFormat: 'OpenAI Chat Completions',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.addressFound, isFalse);
    expect(result.technicalDetail, contains('Failed host lookup'));
    expect(result.message, isNotNull);
  });

  test('the Gemini response shape is parsed', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'models': <dynamic>[
          <String, dynamic>{'name': 'models/gemini-2.0-flash'},
        ],
      }, 200),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      apiFormat: 'Gemini generateContent',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.addressFound, isTrue);
    expect(result.models, <String>['gemini-2.0-flash']);
  });

  test('a Gemini provider sends the key in the query string', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'models': <dynamic>[
          <String, dynamic>{'name': 'models/gemini-2.0-flash'},
        ],
      }, 200),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      apiFormat: 'Gemini generateContent',
      auth: ProbeAuth.bearer('AIza-secret'),
    );

    expect(result.addressFound, isTrue);
    final request = fake.requests.single.options;
    expect(request.uri.queryParameters['key'], 'AIza-secret');
    expect(request.headers.containsKey('Authorization'), isFalse);
  });

  test('the technical detail never contains the API key', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(
        <String, dynamic>{'error': 'the key AIza-secret was rejected'},
        401,
      ),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      apiFormat: 'Gemini generateContent',
      auth: ProbeAuth.bearer('AIza-secret'),
    );

    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains('AIza-secret')));
    expect(result.technicalDetail, contains('***'));
  });

  test('an anonymous check sends no auth header', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'id': 'llama3.2'},
        ],
      }, 200),
    );

    final result = await ConnectionCheckService(dio: dioWith(fake)).check(
      baseUrl: 'http://192.168.1.10:11434/v1',
      apiFormat: 'OpenAI Chat Completions',
      auth: const ProbeAuth.none(),
    );

    expect(result.addressFound, isTrue);
    expect(
      fake.requests.single.options.headers.containsKey('Authorization'),
      isFalse,
    );
  });
}
