import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import '../probe/fake_http_client_adapter.dart';

ProviderInfo _provider({String slug = 'custom', String? apiFormat}) {
  return ProviderInfo(
    slug: slug,
    name: slug,
    baseUrl: 'https://api.example.com/v1',
    status: 'Custom',
    freeModelsCount: 0,
    verifiedProtocols: const <String>[],
    isCustom: true,
    apiFormat: apiFormat,
  );
}

void main() {
  test('uses the Gemini adapter when the provider declares the Gemini format',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'candidates': <dynamic>[]}, 200),
    );

    await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(apiFormat: 'Gemini generateContent'),
      modelId: 'gemini-2.0-flash',
      auth: ProbeAuth.bearer('sk-test'),
    );

    final request = fake.requests.single;
    expect(
      request.options.uri.path,
      '/v1/models/gemini-2.0-flash:generateContent',
    );
    expect(request.options.uri.queryParameters['key'], 'sk-test');
  });

  test('uses the Cohere adapter when the provider declares the Cohere format',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'message': <String, dynamic>{}}, 200),
    );

    await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(apiFormat: 'Cohere v2'),
      modelId: 'command-r',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(fake.requests.single.options.uri.path, '/v1/chat');
  });

  test('uses the OpenAI adapter by default', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
    );

    await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(),
      modelId: 'llama3.2',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(fake.requests.single.options.uri.path, '/v1/chat/completions');
  });

  test('sends the provider auth header to the endpoint', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'choices': <dynamic>[]}, 200),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(),
      modelId: 'llama3.2',
      auth: ProbeAuth.header('x-api-key', 'sk-test'),
    );

    expect(result.ok, isTrue);
    expect(
      fake.requests.single.options.headers['x-api-key'],
      'sk-test',
    );
  });

  test('a provider without a base URL is reported, not requested', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{}, 200),
    );
    const provider = ProviderInfo(
      slug: 'custom',
      name: 'custom',
      status: 'Custom',
      freeModelsCount: 0,
      verifiedProtocols: <String>[],
      isCustom: true,
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: provider,
      modelId: 'llama3.2',
      auth: const ProbeAuth.none(),
    );

    expect(result.ok, isFalse);
    expect(fake.requests, isEmpty);
  });

  test('the technical detail of a failed probe never contains the key',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': 'invalid key sk-test (https://api.example.com/v1?key=sk-test)',
      }, 401),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(),
      modelId: 'llama3.2',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains('sk-test')));
    expect(result.technicalDetail, contains('***'));
  });

  test('a 403 says the key has no access, not a generic provider error',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'forbidden'}, 403),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(),
      modelId: 'llama3.2',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.httpStatus, 403);
    expect(result.message, StringsFa.probeNoAccess);
    expect(result.message, isNot(StringsFa.probeStatusError(403)));
  });

  test(
      'a 404 from an OpenAI-compatible endpoint reports the endpoint or the '
      'model', () async {
    // The model travels in the request body, so a 404 means the path of the
    // base URL is wrong just as often as it means the model is unknown.
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'no such model'}, 404),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(),
      modelId: 'llama3.2',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.httpStatus, 404);
    expect(result.message, StringsFa.probeEndpointOrModel);
    expect(result.message, isNot(StringsFa.probeStatusError(404)));
  });

  test('a 404 from the Gemini endpoint reports a missing model', () async {
    // The Gemini endpoint carries the model in the URL, so a 404 means the
    // service does not know that model.
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'error': 'not found'}, 404),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(apiFormat: 'Gemini generateContent'),
      modelId: 'gemini-2.0-flash',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.httpStatus, 404);
    expect(result.message, StringsFa.probeModelNotFound);
  });

  test('a 404 from the Cohere endpoint reports the endpoint or the model',
      () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'message': 'not found'}, 404),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(apiFormat: 'Cohere v2'),
      modelId: 'command-r',
      auth: ProbeAuth.bearer('sk-test'),
    );

    expect(result.ok, isFalse);
    expect(result.httpStatus, 404);
    expect(result.message, StringsFa.probeEndpointOrModel);
  });

  test('a Gemini key with a space is redacted in its query-encoded form',
      () async {
    // The Gemini endpoint carries the key in the query string, where a space
    // becomes `+` instead of `%20`.
    const key = 'has space';
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'error': 'invalid key has+space',
      }, 401),
    );

    final result = await ModelProbe(dio: dioWith(fake)).probe(
      provider: _provider(apiFormat: 'Gemini generateContent'),
      modelId: 'gemini-2.0-flash',
      auth: ProbeAuth.bearer(key),
    );

    expect(result.ok, isFalse);
    expect(result.technicalDetail, isNotNull);
    expect(result.technicalDetail, isNot(contains('has space')));
    expect(result.technicalDetail, isNot(contains('has+space')));
    expect(result.technicalDetail, contains('***'));
  });
}
