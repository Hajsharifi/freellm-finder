import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/utils/opencode_config_export.dart';

ProviderInfo provider(String slug, {bool requiresKey = true}) => ProviderInfo(
  slug: slug,
  name: slug,
  status: 'online',
  freeModelsCount: 1,
  verifiedProtocols: const <String>[],
  requiresKey: requiresKey,
);

FreeModel model(String slug, String name, int score) => FreeModel(
  rowId: '/models/$slug/$name',
  providerSlug: slug,
  providerName: slug,
  displayName: name,
  detailPath: '/models/$slug/$name',
  score: score,
  modalities: const <String>{},
  noCreditCard: true,
  verified: true,
  free: true,
  statusText: 'Online',
);

void main() {
  final providers = [
    provider('groq'),
    provider('google-gemini'),
    provider('nokey'),
  ];
  final models = [
    model('groq', 'small', 50),
    model('groq', 'big', 90),
    model('google-gemini', 'gem', 80),
    model('nokey', 'free1', 70),
  ];
  final details = <String, ModelDetail>{
    '/models/groq/small': const ModelDetail(
      modelId: 'small',
      baseUrl: 'https://api.groq.example/v1',
      apiFormat: 'OpenAI',
    ),
    '/models/groq/big': const ModelDetail(
      modelId: 'big',
      baseUrl: 'https://api.groq.example/v1/',
      apiFormat: 'OpenAI',
    ),
    '/models/google-gemini/gem': const ModelDetail(
      modelId: 'gem',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      apiFormat: 'Google Gemini native + OpenAI Chat Completions',
    ),
    '/models/nokey/free1': const ModelDetail(
      modelId: 'free1',
      baseUrl: 'https://nokey.example/v1',
      apiFormat: 'OpenAI',
    ),
  };

  test('only providers with a saved key are exported, best model first', () {
    final entries = selectOpenCodeEntries(
      providers: providers,
      models: models,
      detailsByDetailPath: details,
      savedKeySlugs: const {'groq', 'google-gemini'},
    );
    expect(entries.map((e) => e.slug), ['groq', 'google-gemini']);
    expect(entries.first.modelIds, ['big', 'small']);
    expect(entries.first.baseUrl, 'https://api.groq.example/v1');
    // Gemini's native root gains the OpenAI-compatible segment.
    expect(
      entries.last.baseUrl,
      'https://generativelanguage.googleapis.com/v1beta/openai',
    );
  });

  test('favorites outrank score in the fallback order', () {
    final entries = selectOpenCodeEntries(
      providers: providers,
      models: models,
      detailsByDetailPath: details,
      savedKeySlugs: const {'groq'},
      favoriteRowIds: const {'/models/groq/small'},
    );
    expect(entries.single.modelIds, ['small', 'big']);
  });

  test('config embeds env placeholders, not keys, by default', () {
    final entries = selectOpenCodeEntries(
      providers: providers,
      models: models,
      detailsByDetailPath: details,
      savedKeySlugs: const {'groq'},
    );
    final json = buildOpenCodeConfig(
      entries,
      keysBySlug: const {'groq': 'secret-value'},
    );
    expect(json, isNot(contains('secret-value')));
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    expect(decoded['model'], 'groq/big');
    expect(decoded['small_model'], 'groq/small');
    final groq = (decoded['provider'] as Map)['groq'] as Map;
    expect((groq['options'] as Map)['apiKey'], '{env:FREELLM_GROQ_API_KEY}');
    expect(groq['npm'], '@ai-sdk/openai-compatible');
  });

  test('real keys are embedded only when explicitly requested', () {
    const entries = [
      OpenCodeProviderEntry(
        slug: 'groq',
        name: 'Groq',
        baseUrl: 'https://api.groq.example/v1',
        modelIds: ['big'],
      ),
    ];
    final json = buildOpenCodeConfig(
      entries,
      includeKeys: true,
      keysBySlug: const {'groq': 'secret-value'},
    );
    expect(json, contains('secret-value'));
  });
}
