import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/utils/curl_command.dart';

void main() {
  group('buildCurlCommand', () {
    test('OpenAI-compatible command targets chat completions', () {
      final command = buildCurlCommand(
        baseUrl: 'https://openrouter.ai/api/v1/',
        modelId: 'baidu/ernie:free',
        apiFormat: 'OpenAI Chat Completions',
      );

      expect(
        command,
        contains('https://openrouter.ai/api/v1/chat/completions'),
      );
      expect(command, contains(r'$API_KEY'));
      expect(command, contains('"model":"baidu/ernie:free"'));
      expect(command, isNot(contains('//chat')));
    });

    test('Gemini command uses generateContent with the key query param', () {
      final command = buildCurlCommand(
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        modelId: 'gemini-2.0-flash',
        apiFormat: 'Gemini generateContent',
      );

      expect(
        command,
        contains(
          '/models/gemini-2.0-flash:generateContent?key=\$API_KEY',
        ),
      );
      expect(command, contains('"contents"'));
      expect(command, isNot(contains('Authorization')));
    });

    test('Cohere command targets the v2 chat endpoint', () {
      final command = buildCurlCommand(
        baseUrl: 'https://api.cohere.com/v2',
        modelId: 'command-r',
        apiFormat: 'Cohere v2',
      );

      expect(command, contains('https://api.cohere.com/v2/chat'));
      expect(command, contains(r'$API_KEY'));
      expect(command, contains('"model":"command-r"'));
    });
  });
}
