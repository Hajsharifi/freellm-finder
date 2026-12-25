import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/freellm_html_source.dart';

void main() {
  group('FreellmHtmlSource.parse', () {
    late String fixtureHtml;
    late List<FreeModel> models;

    setUpAll(() {
      fixtureHtml =
          File('test/fixtures/freellm_models.html').readAsStringSync();
      models = FreellmHtmlSource.parse(fixtureHtml);
    });

    test('parses exactly 306 model rows', () {
      expect(models.length, equals(306));
    });

    test('parses the OpenRouter GLM row with exact fixture values', () {
      final model = models.firstWhere(
        (m) => m.detailPath == '/models/openrouter/z-ai-glm-5-3',
      );

      expect(model.rowId, isNotEmpty);
      expect(model.providerSlug, equals('openrouter'));
      expect(model.providerName, equals('OpenRouter'));
      expect(
        model.displayName,
        equals('z.ai: glm 5.3 (free)'),
      );
      expect(
        model.detailPath,
        equals('/models/openrouter/z-ai-glm-5-3'),
      );
      expect(model.score, equals(90));
      expect(model.contextTokens, equals(1048576));
      expect(model.modalities, contains('reasoning'));
      expect(model.modalities, contains('text'));
      expect(model.rateLimitText, equals('200 req/day (free tier)'));
      expect(model.noCreditCard, isTrue);
      expect(model.verified, isTrue);
      expect(model.free, isTrue);
      expect(model.statusText, equals('Online'));
      expect(
        model.releasedAt,
        equals(DateTime.fromMillisecondsSinceEpoch(1787011200000, isUtc: true)),
      );
    });

    test('all rows have non-empty required fields', () {
      for (final model in models) {
        expect(model.rowId, isNotEmpty, reason: 'rowId should not be empty');
        expect(
          model.providerSlug,
          isNotEmpty,
          reason: 'providerSlug should not be empty',
        );
        expect(
          model.displayName,
          isNotEmpty,
          reason: 'displayName should not be empty',
        );
        expect(
          model.detailPath,
          isNotEmpty,
          reason: 'detailPath should not be empty',
        );
        expect(
          model.statusText,
          isNotEmpty,
          reason: 'statusText should not be empty',
        );
      }
    });

    test('rowId is unique across all rows', () {
      final ids = models.map((m) => m.rowId).toSet();
      expect(ids.length, equals(models.length));
    });

    test('handles rows with missing optional attributes', () {
      // This row has a valueless data-modality attribute and data-released="0".
      final model = models.firstWhere(
        (m) => m.detailPath == '/models/opencode/big-pickle',
      );

      expect(model.modalities, isEmpty);
      expect(model.score, equals(50));
      expect(model.contextTokens, equals(200000));
      expect(model.releasedAt, isNull);
      expect(model.rateLimitText, isNull);
      expect(model.statusText, equals('Online'));
    });

    test('empty rate limit cells become null', () {
      final withoutRateLimit =
          models.where((m) => m.rateLimitText == null).length;
      expect(withoutRateLimit, greaterThan(0));
    });
  });
}
