import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/eval/fa_quality_eval.dart';

ProviderInfo provider(String slug) => ProviderInfo(
  slug: slug,
  name: slug,
  baseUrl: 'https://example.invalid/v1',
  status: 'active',
  freeModelsCount: 1,
  verifiedProtocols: const [],
);

void main() {
  group('local checks', () {
    test('wrong capital fails, right capital passes', () {
      final check = faEvalTests.firstWhere((t) => t.id == 'capital').check!;
      expect(check.passes('اصفهان'), isFalse);
      expect(check.passes('تهران'), isTrue);
    });

    test('fenced JSON with wrong city fails; bare correct JSON passes', () {
      final check = faEvalTests.firstWhere((t) => t.id == 'json').check!;
      expect(
        check.passes('```json\n{"name": "سارا", "city": "تهران"}\n```'),
        isFalse,
      );
      expect(check.passes('{"name": "سارا", "city": "اصفهان"}'), isTrue);
    });

    test('exact format and Persian numbering', () {
      final exact = faEvalTests
          .firstWhere((t) => t.id == 'exact-format')
          .check!;
      expect(exact.passes('OK-123'), isTrue);
      expect(exact.passes('OK-123.'), isFalse);
      final instruction = faEvalTests
          .firstWhere((t) => t.id == 'instruction')
          .check!;
      expect(instruction.passes('۱. قرمز\n۲. آبی\n۳. سبز'), isTrue);
      expect(instruction.passes('1. قرمز\n2. آبی\n3. سبز'), isFalse);
    });
  });

  group('parseJudgeScore', () {
    test('parses bare scores and rejects prose', () {
      expect(parseJudgeScore('1'), 1);
      expect(parseJudgeScore('0.5'), 0.5);
      expect(parseJudgeScore('0'), 0);
      expect(parseJudgeScore('نمی‌دانم'), isNull);
    });
  });

  group('QualityEvalService', () {
    test('local checks score without judge; judge scores the rest', () async {
      final answers = <String, String>{
        for (final t in faEvalTests) t.id: 'تهران',
      };
      answers['exact-format'] = 'OK-123';
      answers['math-fa'] = '37';
      answers['json'] = '{"name": "سارا", "city": "اصفهان"}';
      answers['code'] = 'def rev(s): return s[::-1]';
      answers['grounded'] = 'الف ارزان‌تر است';
      answers['instruction'] = '۱. قرمز\n۲. آبی\n۳. سبز';
      answers['fa-numbers'] = 'دوازده هزار و سیصد و چهل و پنج';

      Future<String?> chat({
        required ProviderInfo provider,
        required String modelId,
        required String apiKey,
        required String prompt,
      }) async {
        if (provider.slug == 'judge-provider') return '0';
        final test = faEvalTests.firstWhere((t) => t.prompt == prompt);
        return answers[test.id];
      }

      final service = QualityEvalService(chat: chat);
      final noJudge = await service.evaluate(
        provider: provider('groq'),
        modelId: 'm1',
        apiKey: 'k',
      );
      // Only the 8 locally-checked tests score without a judge.
      expect(noJudge.testsTotal, 8);
      expect(noJudge.score, 1);
      expect(noJudge.judgeProviderSlug, isNull);

      final judged = await service.evaluate(
        provider: provider('groq'),
        modelId: 'm1',
        apiKey: 'k',
        judge: (
          provider: provider('judge-provider'),
          modelId: 'judge-model',
          apiKey: 'k2',
        ),
      );
      expect(judged.testsTotal, 12);
      expect(judged.testsPassed, 8);
      expect(judged.judgeProviderSlug, 'judge-provider');
    });

    test('a dead model scores zero instead of throwing', () async {
      final service = QualityEvalService(
        chat:
            ({
              required provider,
              required modelId,
              required apiKey,
              required prompt,
            }) async => null,
      );
      final result = await service.evaluate(
        provider: provider('groq'),
        modelId: 'm1',
        apiKey: 'k',
      );
      expect(result.score, 0);
      expect(result.testsPassed, 0);
    });
  });
}
