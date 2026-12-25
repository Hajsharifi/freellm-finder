import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/data/sources/models_json_source.dart';
import 'package:freellm_finder/data/sources/openrouter_source.dart';

void main() {
  group('ModelsJsonSource.parse', () {
    late String fixtureJson;
    late Map<String, dynamic> fixture;

    setUpAll(() {
      fixtureJson = File('test/fixtures/models.json').readAsStringSync();
      fixture = jsonDecode(fixtureJson) as Map<String, dynamic>;
    });

    test('parses every model listed in the fixture', () {
      final models = ModelsJsonSource.parse(fixtureJson);

      expect(models.length, equals(fixture['count']));
      expect(models.length, equals(537));
    });

    test('first model maps id, provider and name', () {
      final models = ModelsJsonSource.parse(fixtureJson);
      final first = models.first;

      expect(first.rowId, equals('aion-1-0'));
      expect(first.providerSlug, equals('unknown'));
      expect(first.providerName, equals('unknown'));
      expect(first.displayName, equals('aion-1.0'));
      expect(first.free, isTrue);
      expect(first.detailPath, isEmpty);
      expect(first.modalities, isEmpty);
      expect(first.noCreditCard, isTrue);
      expect(first.verified, isFalse);
      expect(first.statusText, equals('Unknown'));
      expect(first.score, isNull);
      expect(first.contextTokens, isNull);
      expect(first.rateLimitText, isNull);
      expect(first.releasedAt, isNotNull);
      expect(first.releasedAt!.toUtc(),
          equals(DateTime.utc(2025, 2, 4, 19, 32, 37)));
    });

    test('parseUpdatedAt reads the document date as UTC', () {
      expect(
        ModelsJsonSource.parseUpdatedAt(fixtureJson),
        equals(DateTime.utc(2026, 10, 18)),
      );
      expect(ModelsJsonSource.parseUpdatedAt('{}'), isNull);
    });

    test('every model has a non-empty id and name', () {
      final models = ModelsJsonSource.parse(fixtureJson);

      for (final model in models) {
        expect(model.rowId, isNotEmpty);
        expect(model.displayName, isNotEmpty);
        expect(model.providerSlug, isNotEmpty);
        expect(model.free, isTrue);
      }
    });
  });

  group('OpenRouterSource.parse', () {
    late String fixtureJson;
    late List<dynamic> fixtureModels;
    late Set<String> freeIds;

    setUpAll(() {
      fixtureJson =
          File('test/fixtures/openrouter_models.json').readAsStringSync();
      final fixture = jsonDecode(fixtureJson) as Map<String, dynamic>;
      fixtureModels = fixture['data'] as List<dynamic>;

      freeIds = fixtureModels
          .cast<Map<String, dynamic>>()
          .where((model) {
            final pricing =
                model['pricing'] as Map<String, dynamic>? ?? const {};
            final id = model['id'] as String;
            return pricing['prompt'] == '0' || id.endsWith(':free');
          })
          .map((model) => model['id'] as String)
          .toSet();
    });

    test('returns only free models', () {
      final models = OpenRouterSource.parse(fixtureJson);

      expect(models, isNotEmpty);
      expect(models.length, lessThan(fixtureModels.length));
      expect(models.length, equals(freeIds.length));

      for (final model in models) {
        expect(
          freeIds,
          contains(model.rowId),
          reason: '${model.rowId} is not a free model in the fixture',
        );
      }
    });

    test('known free model parses context and modalities', () {
      final models = OpenRouterSource.parse(fixtureJson);
      final nemotron = models.firstWhere(
        (model) => model.rowId == 'nvidia/nemotron-3.5-super-vl:free',
      );

      expect(nemotron.providerSlug, equals('nvidia'));
      expect(nemotron.providerName, equals('nvidia'));
      expect(
          nemotron.displayName, equals('NVIDIA: Nemotron 3.5 Super VL (free)'));
      expect(nemotron.contextTokens, equals(1000000));
      expect(nemotron.modalities, isNotEmpty);
      expect(
          nemotron.modalities, containsAll(<String>['text', 'image', 'video']));
      expect(nemotron.free, isTrue);
      expect(nemotron.detailPath, isEmpty);
      expect(nemotron.noCreditCard, isTrue);
      expect(nemotron.verified, isFalse);
      expect(nemotron.statusText, equals('Unknown'));
      expect(nemotron.score, isNull);
      expect(nemotron.rateLimitText, isNull);
      expect(nemotron.releasedAt, isNotNull);
    });

    test('zero-priced model without :free suffix is included', () {
      final models = OpenRouterSource.parse(fixtureJson);
      final ids = models.map((model) => model.rowId).toSet();

      expect(ids, contains('openrouter/free'));
      expect(ids, contains('google/lyria-3-pro-preview'));
    });
  });
}
