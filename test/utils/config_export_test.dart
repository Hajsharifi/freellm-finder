import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';
import 'package:freellm_finder/utils/config_export.dart';

void main() {
  group('buildToolConfig', () {
    test('emits an OpenAI-compatible config with a key placeholder', () {
      final config = buildToolConfig(
        name: 'Gemini 2.0 Flash',
        baseUrl: 'https://example.com/v1/',
        modelId: 'gemini-2-flash',
        apiFormat: 'OpenAI Chat Completions',
      );

      expect(config.api, 'openai');
      expect(config.keyPlaceholder, r'$FREELLM_API_KEY');

      final json = jsonDecode(config.toJson()) as Map<String, dynamic>;
      expect(json['name'], 'Gemini 2.0 Flash');
      // A trailing slash is normal in the catalogue and must not reach the
      // config: most tools append paths without checking.
      expect(json['base_url'], 'https://example.com/v1');
      expect(json['model'], 'gemini-2-flash');
      expect(json['api'], 'openai');
      expect(json['key'], r'$FREELLM_API_KEY');
    });

    test('a gemini provider is exported as gemini', () {
      final config = buildToolConfig(
        name: 'Gemini 2.0 Flash',
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        modelId: 'gemini-2-flash',
        apiFormat: 'Gemini generateContent',
      );

      expect(config.api, 'gemini');
      expect(
        jsonDecode(config.toJson())['api'],
        'gemini',
      );
    });

    test('a cohere provider is exported as cohere', () {
      final config = buildToolConfig(
        name: 'Command R',
        baseUrl: 'https://api.cohere.com/v1',
        modelId: 'command-r',
        apiFormat: 'Cohere v2',
      );

      expect(config.api, 'cohere');
    });

    test('an empty api format falls back to the provider slug', () {
      final openAi = buildToolConfig(
        name: 'Some model',
        baseUrl: 'https://example.com/v1',
        modelId: 'm',
        apiFormat: null,
        providerSlug: 'openrouter',
      );
      final gemini = buildToolConfig(
        name: 'Some model',
        baseUrl: 'https://example.com/v1',
        modelId: 'm',
        apiFormat: null,
        providerSlug: 'google-gemini',
      );

      expect(openAi.api, 'openai');
      expect(gemini.api, 'gemini');
    });

    test('the key placeholder is the only key in the output', () {
      final config = buildToolConfig(
        name: 'M',
        baseUrl: 'https://example.com/v1',
        modelId: 'm',
        apiFormat: 'OpenAI',
      );

      final json = config.toJson();
      expect(json, contains(r'$FREELLM_API_KEY'));
      // The placeholder is the value of `key`, so the JSON has exactly one
      // occurrence of it.
      expect(r'$FREELLM_API_KEY'.allMatches(json), hasLength(1));
    });

    test('the JSON is a single line', () {
      final config = buildToolConfig(
        name: 'M',
        baseUrl: 'https://example.com/v1',
        modelId: 'm',
        apiFormat: 'OpenAI',
      );

      expect(config.toJson(), isNot(contains('\n')));
    });

    test('a model id with a quote cannot break the JSON', () {
      final config = buildToolConfig(
        name: 'Weird"model',
        baseUrl: 'https://example.com/v1',
        modelId: 'mo"del',
        apiFormat: 'OpenAI',
      );

      final decoded = jsonDecode(config.toJson()) as Map<String, dynamic>;
      expect(decoded['name'], 'Weird"model');
      expect(decoded['model'], 'mo"del');
    });
  });

  group('ApiFormat', () {
    test('every protocol has a wire name', () {
      expect(apiWireName(ProviderProtocol.openAi), 'openai');
      expect(apiWireName(ProviderProtocol.gemini), 'gemini');
      expect(apiWireName(ProviderProtocol.cohere), 'cohere');
    });
  });

  group('buildToolConfig', () {
    test('the API comes from the address, not from a guess', () {
      final config = buildToolConfig(
        name: 'M',
        baseUrl: 'https://example.com/v1',
        modelId: 'm',
        apiFormat: 'anything unusual',
        providerSlug: 'whatever',
      );

      // An unknown address means the tool gets the default, and the key
      // placeholder is still the only credential in the output.
      expect(config.api, 'openai');
      expect(config.toJson(), contains(r'$FREELLM_API_KEY'));
    });
  });

  group('toolConfigForModel', () {
    test('a model with details is exported with its own base URL', () {
      const model = FreeModel(
        rowId: '/models/openrouter/m',
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        displayName: 'Model',
        detailPath: '/models/openrouter/m',
        modalities: <String>{'text'},
        noCreditCard: true,
        verified: false,
        free: true,
        statusText: 'Online',
      );
      const detail = ModelDetail(
        modelId: 'real-model-id',
        baseUrl: 'https://openrouter.ai/api/v1',
        apiFormat: 'OpenAI Chat Completions',
      );

      final config = toolConfigForModel(model, detail: detail);

      expect(config?.name, 'Model');
      expect(config?.modelId, 'real-model-id');
      expect(config?.baseUrl, 'https://openrouter.ai/api/v1');
      expect(config?.api, 'openai');
    });

    test('a model without details cannot be exported', () {
      const model = FreeModel(
        rowId: '/models/openrouter/m',
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        displayName: 'Model',
        detailPath: '/models/openrouter/m',
        modalities: <String>{'text'},
        noCreditCard: true,
        verified: false,
        free: true,
        statusText: 'Online',
      );

      expect(toolConfigForModel(model), isNull);
    });
  });

  group('toolConfigForLiveModel', () {
    test('the provider name is part of the display name', () {
      final config = toolConfigForLiveModel(
        providerName: 'Groq',
        providerSlug: 'groq',
        modelId: 'llama-3',
        baseUrl: 'https://api.groq.com/openai/v1',
        apiFormat: 'OpenAI Chat Completions',
      );

      expect(config.name, 'Groq / llama-3');
      expect(config.modelId, 'llama-3');
      expect(config.api, 'openai');
    });

    test('a provider slug alone is enough to pick the format', () {
      final config = toolConfigForLiveModel(
        providerName: 'Gemini',
        providerSlug: 'google-gemini',
        modelId: 'gemini-2-flash',
        baseUrl: 'https://example.com/v1beta',
        apiFormat: '',
      );

      expect(config.api, 'gemini');
    });
  });
}
