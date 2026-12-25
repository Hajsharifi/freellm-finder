import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/data/sources/status_json_source.dart';

void main() {
  group('StatusJsonSource.parse', () {
    late String fixtureJson;

    setUpAll(() {
      final fixtureFile = File('test/fixtures/status.json');
      fixtureJson = fixtureFile.readAsStringSync();
    });

    test('parses exactly 23 providers', () {
      final providers = StatusJsonSource.parse(fixtureJson);
      expect(providers.length, equals(23));
    });

    test('groq provider has correct fields', () {
      final providers = StatusJsonSource.parse(fixtureJson);
      final groq = providers.firstWhere((p) => p.slug == 'groq');

      expect(groq.name, equals('Groq'));
      expect(groq.baseUrl, equals('https://api.groq.com/openai/v1'));
      expect(groq.apiKeyUrl, equals('https://console.groq.com/keys'));
      expect(groq.freeModelsCount, equals(9));
      expect(groq.status, equals('Operational'));
      expect(
          groq.verifiedProtocols,
          equals([
            'OpenAI Chat Completions',
            'OpenAI Responses',
          ]));
    });

    test('all providers have required fields', () {
      final providers = StatusJsonSource.parse(fixtureJson);

      for (final provider in providers) {
        expect(provider.slug, isNotEmpty, reason: 'slug should not be empty');
        expect(provider.name, isNotEmpty, reason: 'name should not be empty');
        expect(provider.status, isNotEmpty,
            reason: 'status should not be empty');
        expect(
          provider.freeModelsCount,
          greaterThanOrEqualTo(0),
          reason: 'freeModelsCount should be >= 0',
        );
        expect(
          provider.verifiedProtocols,
          isNotEmpty,
          reason: 'verifiedProtocols should not be empty',
        );
        for (final protocol in provider.verifiedProtocols) {
          expect(protocol, isNotEmpty, reason: 'protocol should not be empty');
        }
      }
    });

    test('nvidia-nim provider has correct fields', () {
      final providers = StatusJsonSource.parse(fixtureJson);
      final nvidia = providers.firstWhere((p) => p.slug == 'nvidia-nim');

      expect(nvidia.name, equals('NVIDIA NIM'));
      expect(nvidia.baseUrl, equals('https://integrate.api.nvidia.com/v1'));
      expect(nvidia.apiKeyUrl,
          equals('https://build.nvidia.com/settings/api-keys'));
      expect(nvidia.freeModelsCount, equals(83));
      expect(nvidia.status, equals('Operational'));
      expect(nvidia.verifiedProtocols, equals(['OpenAI Chat Completions']));
    });

    test('parseUpdatedAt reads the catalog date as UTC', () {
      expect(
        StatusJsonSource.parseUpdatedAt(fixtureJson),
        equals(DateTime.utc(2026, 12, 24)),
      );
      expect(
        StatusJsonSource.parseUpdatedAt('{"generated_at": "2026-12-20"}'),
        equals(DateTime.utc(2026, 12, 20)),
      );
      expect(StatusJsonSource.parseUpdatedAt('{}'), isNull);
    });

    test('providers with empty base_url have null baseUrl', () {
      final providers = StatusJsonSource.parse(fixtureJson);
      final perch = providers.firstWhere((p) => p.slug == 'perch-ai');

      expect(perch.baseUrl, isNull);
      expect(perch.apiKeyUrl, isNull);
    });
  });
}
