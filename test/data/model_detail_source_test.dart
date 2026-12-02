import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';

void main() {
  group('ModelDetailSource.parse', () {
    late String fixtureHtml;

    setUpAll(() {
      fixtureHtml = File('test/fixtures/model_detail.html').readAsStringSync();
    });

    test('parses the API details section with exact fixture values', () {
      final detail = ModelDetailSource.parse(fixtureHtml);

      expect(detail.modelId, equals('baidu/ernie-5.5-flash-preview:free'));
      expect(detail.baseUrl, equals('https://openrouter.ai/api/v1'));
      expect(detail.apiFormat, contains('OpenAI Chat Completions'));
      expect(
        detail.apiFormat,
        equals('OpenAI Chat Completions + OpenAI Responses'),
      );
    });

    test('throws FormatException when the API details section is missing', () {
      expect(
        () => ModelDetailSource.parse('<html><body>no details</body></html>'),
        throwsFormatException,
      );
    });

    test('throws FormatException when required values are missing', () {
      const html = '''
        <section class="api-details">
          <div class="api-details-grid">
            <div class="api-detail">
              <span>Base URL</span>
              <div class="api-detail-value"><code>https://example.com/v1</code></div>
            </div>
          </div>
        </section>
      ''';

      expect(() => ModelDetailSource.parse(html), throwsFormatException);
    });
  });
}
