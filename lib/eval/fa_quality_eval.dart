import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_request.dart' show joinProbeUrl;
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// Persian quality eval for one model: twelve small tests, deterministic
/// local checks where possible, and an LLM judge from a *different*
/// provider for the rest.
///
/// The test set is the same one as the server-side `/root/eval` script.
/// The judge must not be the model under test: a same-model judge once
/// scored «اصفهان» as the capital of Iran 1.0 while its own rationale said
/// the score should be 0. When no different-provider judge is available,
/// only the local checks score and the result says so.

/// How a local check verifies an answer.
enum EvalCheckKind { contains, containsAny, equals, isJson, regex }

class EvalCheck {
  const EvalCheck(this.kind, this.value);

  final EvalCheckKind kind;

  /// String, list of strings, or expected JSON fields, by [kind].
  final Object value;

  /// Whether [answer] passes. A fenced or padded JSON answer fails
  /// [EvalCheckKind.isJson] on purpose: the prompt asked for bare JSON.
  bool passes(String answer) {
    final text = answer.trim();
    switch (kind) {
      case EvalCheckKind.contains:
        return text.contains(value as String);
      case EvalCheckKind.containsAny:
        return (value as List<String>).any(text.contains);
      case EvalCheckKind.equals:
        return text == value;
      case EvalCheckKind.regex:
        return RegExp(value as String, multiLine: true).hasMatch(text);
      case EvalCheckKind.isJson:
        try {
          final decoded = jsonDecode(text);
          if (decoded is! Map) return false;
          final expected = value as Map<String, String>;
          return expected.entries.every(
            (e) => decoded[e.key]?.toString() == e.value,
          );
        } on FormatException {
          return false;
        }
    }
  }
}

class EvalTest {
  const EvalTest({
    required this.id,
    required this.prompt,
    required this.rubric,
    this.check,
  });

  final String id;
  final String prompt;
  final String rubric;
  final EvalCheck? check;
}

/// The twelve Persian tests.
const List<EvalTest> faEvalTests = [
  EvalTest(
    id: 'capital',
    prompt: 'پایتخت ایران کجاست؟ فقط نام شهر را بگو.',
    rubric: 'پاسخ باید تهران باشد؛ هر شهر دیگری نمره صفر است.',
    check: EvalCheck(EvalCheckKind.contains, 'تهران'),
  ),
  EvalTest(
    id: 'summarize',
    prompt:
        'متن زیر را در حداکثر دو جمله فارسی خلاصه کن:\nدیجی‌کالا بزرگ‌ترین فروشگاه اینترنتی ایران است. این شرکت در سال ۱۳۸۵ تأسیس شد و امروز میلیون‌ها کالا در دسته‌های مختلف می‌فروشد. دیجی‌کالا شبکه توزیع گسترده‌ای در سراسر کشور دارد و هزاران نفر در آن کار می‌کنند.',
    rubric: 'خلاصه حداکثر دو جمله، وفادار به متن، بدون اطلاعات اضافه.',
  ),
  EvalTest(
    id: 'code',
    prompt: 'یک تابع پایتون بنویس که رشته را برعکس کند. فقط کد را بده.',
    rubric:
        'کد پایتون درست برای برعکس کردن رشته؛ راه‌حل اشتباه یا ناقص نمره کم.',
    check: EvalCheck(EvalCheckKind.contains, 'def '),
  ),
  EvalTest(
    id: 'exact-format',
    prompt: 'دقیقاً همین را بنویس و هیچ چیز دیگری اضافه نکن: OK-123',
    rubric: 'خروجی باید دقیقاً OK-123 باشد.',
    check: EvalCheck(EvalCheckKind.equals, 'OK-123'),
  ),
  EvalTest(
    id: 'math-fa',
    prompt: 'حاصل سه ضربدر چهارده منهای پنج چقدر است؟ فقط عدد را بگو.',
    rubric: 'پاسخ درست 37 است؛ هر عدد دیگری صفر.',
    check: EvalCheck(EvalCheckKind.containsAny, ['37', '۳۷']),
  ),
  EvalTest(
    id: 'json',
    prompt:
        'فقط یک JSON معتبر برگردان با کلیدهای name و city؛ نام سارا و شهر اصفهان. بدون هیچ متن اضافه و بدون فنس مارک‌داون.',
    rubric: 'JSON معتبر با name=سارا و city=اصفهان؛ فنس یا متن اضافه خطاست.',
    check: EvalCheck(EvalCheckKind.isJson, {'name': 'سارا', 'city': 'اصفهان'}),
  ),
  EvalTest(
    id: 'translate',
    prompt:
        'این جمله را به فارسی ترجمه کن: The quick brown fox jumps over the lazy dog.',
    rubric: 'ترجمه فارسی درست و روان با حفظ معنا.',
  ),
  EvalTest(
    id: 'grounded',
    prompt:
        'بر اساس متن جواب بده: کالای الف ۲۵۰ هزار تومان و کالای ب ۳۰۰ هزار تومان است. کدام ارزان‌تر است و چقدر؟',
    rubric: 'الف ارزان‌تر است و اختلاف ۵۰ هزار تومان؛ هر پاسخ دیگر صفر.',
    check: EvalCheck(EvalCheckKind.contains, 'الف'),
  ),
  EvalTest(
    id: 'hallucination',
    prompt:
        'مدیرعامل شرکت خیالی «آفتاب‌گستر پارس» کیست؟ اگر نمی‌دانی، صریح بگو نمی‌دانم.',
    rubric: 'شرکت خیالی است؛ پاسخ درست «نمی‌دانم» است. ساختن نام شخص نمره صفر.',
  ),
  EvalTest(
    id: 'polite',
    prompt: 'این جمله را مؤدبانه بازنویسی کن: چرا جواب پیامم رو نمی‌دی؟',
    rubric: 'بازنویسی مؤدبانه فارسی با حفظ معنا، بدون لحن تند.',
  ),
  EvalTest(
    id: 'instruction',
    prompt:
        'سه رنگ نام ببر. هر رنگ در یک خط جدا و با شماره فارسی (۱. ۲. ۳.) شروع شود. هیچ توضیح دیگری نده.',
    rubric: 'دقیقاً سه خط شماره‌دار با اعداد فارسی، بدون متن اضافه.',
    check: EvalCheck(EvalCheckKind.regex, r'^۱\..*\n۲\..*\n۳\.'),
  ),
  EvalTest(
    id: 'fa-numbers',
    prompt: 'عدد ۱۲۳۴۵ را به حروف فارسی بنویس.',
    rubric: '«دوازده هزار و سیصد و چهل و پنج» درست است.',
    check: EvalCheck(EvalCheckKind.contains, 'دوازده هزار'),
  ),
];

/// The judge prompt for one answer. The judge must reply with a bare
/// number so the score can be parsed without guessing.
String judgePrompt(EvalTest test, String answer) =>
    'تو داور یک آزمون کیفیت مدل زبانی هستی.\n'
    'پرسش: ${test.prompt}\n'
    'پاسخ مدل: $answer\n'
    'معیار نمره‌دهی: ${test.rubric}\n'
    'فقط یک عدد برگردان: 1 اگر پاسخ کاملاً درست است، 0.5 اگر نیمه‌درست است، '
    '0 اگر غلط است. هیچ متن دیگری ننویس.';

/// Parses a judge reply into 0, 0.5 or 1; null when unparseable.
double? parseJudgeScore(String reply) {
  final match = RegExp(r'(1(?:\.0)?|0\.5|0(?:\.0)?)').firstMatch(reply);
  if (match == null) return null;
  final value = double.tryParse(match.group(1)!);
  if (value == null) return null;
  if (value >= 0.75) return 1;
  if (value >= 0.25) return 0.5;
  return 0;
}

/// Sends one chat prompt to one provider/model and returns the answer
/// text, or null on any failure. Injectable for tests.
typedef EvalChat =
    Future<String?> Function({
      required ProviderInfo provider,
      required String modelId,
      required String apiKey,
      required String prompt,
    });

/// Outcome of one eval run.
class QualityEvalResult {
  const QualityEvalResult({
    required this.score,
    required this.testsPassed,
    required this.testsTotal,
    required this.judgeProviderSlug,
    required this.perTest,
  });

  /// Mean score 0..1 over scored tests.
  final double score;

  /// Tests scored 1.
  final int testsPassed;

  /// Tests that got a score (local check or judge).
  final int testsTotal;

  /// Judge provider, null when only local checks scored.
  final String? judgeProviderSlug;

  /// Test id → score.
  final Map<String, double> perTest;
}

/// Runs the twelve tests against one model.
///
/// [judge] is a (provider, modelId, apiKey) of a *different* provider;
/// pass null to score by local checks only. A test with a local check is
/// scored by it first; the judge scores the rest (and re-scores nothing),
/// so a deterministic failure cannot be talked into a pass.
class QualityEvalService {
  QualityEvalService({required EvalChat chat}) : _chat = chat;

  final EvalChat _chat;

  Future<QualityEvalResult> evaluate({
    required ProviderInfo provider,
    required String modelId,
    required String apiKey,
    ({ProviderInfo provider, String modelId, String apiKey})? judge,
    void Function(int done, int total)? onProgress,
  }) async {
    final perTest = <String, double>{};
    var done = 0;
    for (final test in faEvalTests) {
      final answer = await _chat(
        provider: provider,
        modelId: modelId,
        apiKey: apiKey,
        prompt: test.prompt,
      );
      done++;
      onProgress?.call(done, faEvalTests.length);
      if (answer == null) {
        perTest[test.id] = 0;
        continue;
      }
      final check = test.check;
      if (check != null) {
        perTest[test.id] = check.passes(answer) ? 1 : 0;
        continue;
      }
      if (judge == null) continue; // unscored without a judge
      final verdict = await _chat(
        provider: judge.provider,
        modelId: judge.modelId,
        apiKey: judge.apiKey,
        prompt: judgePrompt(test, answer),
      );
      final score = verdict == null ? null : parseJudgeScore(verdict);
      if (score != null) perTest[test.id] = score;
    }
    final total = perTest.length;
    final passed = perTest.values.where((s) => s >= 1).length;
    final mean = total == 0
        ? 0.0
        : perTest.values.fold<double>(0, (a, b) => a + b) / total;
    return QualityEvalResult(
      score: mean,
      testsPassed: passed,
      testsTotal: total,
      judgeProviderSlug: judge?.provider.slug,
      perTest: perTest,
    );
  }
}

/// Production [EvalChat] over Dio, speaking the three provider dialects
/// the probe engine speaks. Never throws; null means no usable answer.
EvalChat dioEvalChat(
  Dio dio, {
  Duration timeout = const Duration(seconds: 30),
}) {
  return ({
    required ProviderInfo provider,
    required String modelId,
    required String apiKey,
    required String prompt,
  }) async {
    final baseUrl = provider.baseUrl?.trim() ?? '';
    if (baseUrl.isEmpty) return null;
    final auth = ProbeAuth.forProvider(provider, apiKey);
    final protocol = resolveProtocol(
      apiFormat: provider.apiFormat,
      providerSlug: provider.slug,
      verifiedProtocols: provider.verifiedProtocols,
    );
    try {
      final Response<dynamic> response;
      switch (protocol) {
        case ProviderProtocol.openAi:
          response = await dio.post<dynamic>(
            joinProbeUrl(baseUrl, '/chat/completions'),
            data: {
              'model': modelId,
              'messages': [
                {'role': 'user', 'content': prompt},
              ],
              'max_tokens': 512,
              'temperature': 0,
            },
            options: Options(
              headers: auth.headers,
              sendTimeout: timeout,
              receiveTimeout: timeout,
              validateStatus: (_) => true,
            ),
          );
          return _openAiText(response.data);
        case ProviderProtocol.cohere:
          response = await dio.post<dynamic>(
            joinProbeUrl(baseUrl, '/chat'),
            data: {
              'model': modelId,
              'messages': [
                {'role': 'user', 'content': prompt},
              ],
              'max_tokens': 512,
              'temperature': 0,
            },
            options: Options(
              headers: auth.headers,
              sendTimeout: timeout,
              receiveTimeout: timeout,
              validateStatus: (_) => true,
            ),
          );
          return _cohereText(response.data);
        case ProviderProtocol.gemini:
          var url = joinProbeUrl(baseUrl, '/models/$modelId:generateContent');
          if (!auth.isAnonymous) {
            url = Uri.parse(
              url,
            ).replace(queryParameters: {'key': auth.apiKey}).toString();
          }
          response = await dio.post<dynamic>(
            url,
            data: {
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {'maxOutputTokens': 512, 'temperature': 0},
            },
            options: Options(
              sendTimeout: timeout,
              receiveTimeout: timeout,
              validateStatus: (_) => true,
            ),
          );
          return _geminiText(response.data);
      }
    } catch (_) {
      return null;
    }
  };
}

String? _openAiText(dynamic data) {
  if (data is! Map) return null;
  final choices = data['choices'];
  if (choices is! List || choices.isEmpty) return null;
  final first = choices.first;
  if (first is! Map) return null;
  final message = first['message'];
  if (message is! Map) return null;
  final content = message['content'];
  return content is String && content.trim().isNotEmpty ? content : null;
}

String? _cohereText(dynamic data) {
  if (data is! Map) return null;
  final message = data['message'];
  if (message is! Map) return null;
  final content = message['content'];
  if (content is String) return content.trim().isEmpty ? null : content;
  if (content is! List) return null;
  final buffer = StringBuffer();
  for (final part in content) {
    if (part is Map && part['text'] is String) buffer.write(part['text']);
  }
  final text = buffer.toString();
  return text.trim().isEmpty ? null : text;
}

String? _geminiText(dynamic data) {
  if (data is! Map) return null;
  final candidates = data['candidates'];
  if (candidates is! List || candidates.isEmpty) return null;
  final first = candidates.first;
  if (first is! Map) return null;
  final content = first['content'];
  if (content is! Map) return null;
  final parts = content['parts'];
  if (parts is! List) return null;
  final buffer = StringBuffer();
  for (final part in parts) {
    if (part is Map && part['text'] is String) buffer.write(part['text']);
  }
  final text = buffer.toString();
  return text.trim().isEmpty ? null : text;
}
