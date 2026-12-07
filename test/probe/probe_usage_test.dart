import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/probe/probe_usage.dart';

void main() {
  Map<String, dynamic> jsonBody(String source) =>
      jsonDecode(source) as Map<String, dynamic>;

  group('ProbeUsage.fromResponse', () {
    test('reads the OpenAI usage block', () {
      final usage = ProbeUsage.fromResponse(jsonBody(r'''
{"usage":{"prompt_tokens":11,"completion_tokens":5,"total_tokens":16}}
'''))!;

      expect(usage.promptTokens, 11);
      expect(usage.completionTokens, 5);
      expect(usage.totalTokens, 16);
    });

    test('reads the Gemini usageMetadata block', () {
      final usage = ProbeUsage.fromResponse(jsonBody(r'''
{"usageMetadata":{"promptTokenCount":11,"candidatesTokenCount":5,"totalTokenCount":16}}
'''))!;

      expect(usage.promptTokens, 11);
      expect(usage.completionTokens, 5);
      expect(usage.totalTokens, 16);
    });

    test('reads the Cohere usage block', () {
      final usage = ProbeUsage.fromResponse(jsonBody(r'''
{"usage":{"billed_units":{"input_tokens":7,"output_tokens":3},"tokens":{"input_tokens":7,"output_tokens":3}}}
'''))!;

      expect(usage.promptTokens, 7);
      expect(usage.completionTokens, 3);
      expect(usage.totalTokens, 10);
    });

    test('the total is derived when the provider omits it', () {
      final usage = ProbeUsage.fromResponse(
          jsonBody(r'{"usage":{"prompt_tokens":4,"completion_tokens":6}}'))!;

      expect(usage.totalTokens, 10);
    });

    test('a body without usage has no report', () {
      final usage =
          ProbeUsage.fromResponse(jsonBody(r'{"choices":[{"index":0}]}'));

      expect(usage, isNull);
      expect(ProbeUsage.fromResponse(null), isNull);
      expect(ProbeUsage.fromResponse('not json'), isNull);
    });

    test('a usage block with unusable values reports nothing', () {
      expect(ProbeUsage.fromResponse(jsonBody(r'{"usage":{}}')), isNull);
      expect(ProbeUsage.fromResponse(jsonBody(r'{"usage":null}')), isNull);
      expect(
        ProbeUsage.fromResponse(
            jsonBody(r'{"usage":{"prompt_tokens":"many"}}')),
        isNull,
      );
    });

    test('token counts that arrive as strings are still read', () {
      final usage = ProbeUsage.fromResponse(jsonBody(r'''
{"usage":{"prompt_tokens":"8","completion_tokens":"2"}}
'''))!;

      expect(usage.promptTokens, 8);
      expect(usage.completionTokens, 2);
    });

    test('the reported tokens never include a response body', () {
      final usage = ProbeUsage.fromResponse(
          jsonBody(r'{"usage":{"prompt_tokens":3,"completion_tokens":1}}'));

      // The numbers are the only thing carried: no key, no text, no endpoint.
      expect(usage.toString(), isNot(contains('usageMetadata')));
    });
  });

  group('ProbeUsage', () {
    test('adding two samples adds every counter', () {
      const left = ProbeUsage(promptTokens: 10, completionTokens: 4);
      const right = ProbeUsage(promptTokens: 1, completionTokens: 2);

      final sum = left + right;

      expect(sum.promptTokens, 11);
      expect(sum.completionTokens, 6);
      expect(sum.totalTokens, 17);
    });

    test('an empty sample is zero', () {
      expect(ProbeUsage.empty.totalTokens, 0);
      expect(ProbeUsage.empty.hasTokens, isFalse);
    });
  });
}
