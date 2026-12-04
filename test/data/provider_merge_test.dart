import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/provider_merge.dart';

ProviderInfo _provider(String slug, {String? baseUrl, bool isCustom = false}) {
  return ProviderInfo(
    slug: slug,
    name: slug,
    baseUrl: baseUrl,
    status: 'Operational',
    freeModelsCount: 0,
    verifiedProtocols: const <String>[],
    isCustom: isCustom,
  );
}

void main() {
  test('custom providers are appended after the catalog providers', () {
    final merged = mergeProviders(
      catalog: <ProviderInfo>[_provider('openrouter')],
      custom: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
    );

    expect(
      merged.map((provider) => provider.slug),
      <String>['openrouter', 'custom-ollama'],
    );
  });

  test('an override replaces the base URL', () {
    final merged = mergeProviders(
      catalog: <ProviderInfo>[_provider('openrouter', baseUrl: 'https://a/v1')],
      custom: <ProviderInfo>[],
      overrides: <String, String>{'openrouter': 'https://b/v1'},
    );

    expect(merged.single.baseUrl, 'https://b/v1');
  });

  test('an override also applies to a custom provider', () {
    final merged = mergeProviders(
      catalog: <ProviderInfo>[],
      custom: <ProviderInfo>[
        _provider('custom-ollama', baseUrl: 'http://a/v1', isCustom: true),
      ],
      overrides: <String, String>{'custom-ollama': 'http://b/v1'},
    );

    expect(merged.single.baseUrl, 'http://b/v1');
  });

  test('an empty override keeps the original base URL', () {
    final merged = mergeProviders(
      catalog: <ProviderInfo>[_provider('openrouter', baseUrl: 'https://a/v1')],
      custom: <ProviderInfo>[],
      overrides: <String, String>{'openrouter': '   '},
    );

    expect(merged.single.baseUrl, 'https://a/v1');
  });

  test('an override for an unknown slug is ignored', () {
    final merged = mergeProviders(
      catalog: <ProviderInfo>[_provider('openrouter', baseUrl: 'https://a/v1')],
      custom: <ProviderInfo>[],
      overrides: <String, String>{'unknown': 'https://b/v1'},
    );

    expect(merged, hasLength(1));
    expect(merged.single.baseUrl, 'https://a/v1');
  });
}
