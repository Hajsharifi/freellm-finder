import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';

ProviderInfo _provider({
  String slug = 'openrouter',
  bool isCustom = false,
  String? apiFormat,
  List<String> modelIds = const <String>[],
  String? authHeader,
  bool requiresKey = true,
}) {
  return ProviderInfo(
    slug: slug,
    name: 'OpenRouter',
    baseUrl: 'https://openrouter.ai/api/v1',
    status: 'Operational',
    freeModelsCount: 20,
    verifiedProtocols: const <String>['OpenAI Chat Completions'],
    isCustom: isCustom,
    apiFormat: apiFormat,
    modelIds: modelIds,
    authHeader: authHeader,
    requiresKey: requiresKey,
  );
}

void main() {
  test('a catalog provider keeps the custom defaults', () {
    final provider = _provider();

    expect(provider.isCustom, isFalse);
    expect(provider.apiFormat, isNull);
    expect(provider.modelIds, isEmpty);
    expect(provider.authHeader, isNull);
    expect(provider.requiresKey, isTrue);
  });

  test('copyWith replaces the custom fields', () {
    final provider = _provider().copyWith(
      isCustom: true,
      apiFormat: 'Cohere v2',
      modelIds: const <String>['command-r'],
      authHeader: 'x-api-key',
      requiresKey: false,
    );

    expect(provider.isCustom, isTrue);
    expect(provider.apiFormat, 'Cohere v2');
    expect(provider.modelIds, <String>['command-r']);
    expect(provider.authHeader, 'x-api-key');
    expect(provider.requiresKey, isFalse);
  });

  test('equality includes the custom fields', () {
    expect(_provider(), _provider());
    expect(
      _provider().hashCode,
      _provider().hashCode,
    );
    expect(
      _provider(modelIds: const <String>['a']),
      isNot(_provider(modelIds: const <String>['b'])),
    );
    expect(_provider(isCustom: true), isNot(_provider()));
    expect(
      _provider(apiFormat: 'Cohere v2'),
      isNot(_provider(apiFormat: 'OpenAI Chat Completions')),
    );
    expect(
      _provider(authHeader: 'x-api-key'),
      isNot(_provider(authHeader: 'x-token')),
    );
    expect(_provider(requiresKey: false), isNot(_provider()));
  });
}
