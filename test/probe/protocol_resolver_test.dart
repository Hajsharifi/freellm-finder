import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/api_format.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

void main() {
  test('an explicit api format wins over the provider slug', () {
    expect(
      resolveProtocol(
        apiFormat: ApiFormat.cohereV2.label,
        providerSlug: 'google-gemini',
      ),
      ProviderProtocol.cohere,
    );
    expect(
      resolveProtocol(
        apiFormat: ApiFormat.geminiNative.label,
        providerSlug: 'cohere',
      ),
      ProviderProtocol.gemini,
    );
  });

  test('the google-gemini slug still resolves to gemini', () {
    expect(
      resolveProtocol(providerSlug: 'google-gemini'),
      ProviderProtocol.gemini,
    );
    expect(
      resolveProtocol(
        providerSlug: 'some-provider',
        verifiedProtocols: const <String>['Gemini generateContent'],
      ),
      ProviderProtocol.gemini,
    );
  });

  test('the cohere slug still resolves to cohere', () {
    expect(
      resolveProtocol(providerSlug: 'cohere'),
      ProviderProtocol.cohere,
    );
    expect(
      resolveProtocol(
        providerSlug: 'some-provider',
        verifiedProtocols: const <String>['Cohere v2'],
      ),
      ProviderProtocol.cohere,
    );
  });

  test('unknown providers fall back to the OpenAI protocol', () {
    expect(
      resolveProtocol(providerSlug: 'openrouter'),
      ProviderProtocol.openAi,
    );
    expect(
      resolveProtocol(apiFormat: 'something else', providerSlug: 'openrouter'),
      ProviderProtocol.openAi,
    );
  });

  test('ApiFormat.tryParse matches labels case-insensitively', () {
    expect(ApiFormat.tryParse('OpenAI Chat Completions'), ApiFormat.openAiChat);
    expect(ApiFormat.tryParse('  gemini generatecontent  '),
        ApiFormat.geminiNative);
    expect(ApiFormat.tryParse('Cohere v2'), ApiFormat.cohereV2);
    expect(ApiFormat.tryParse('unknown'), isNull);
    expect(ApiFormat.tryParse(null), isNull);
  });
}
