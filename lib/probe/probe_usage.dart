import 'dart:convert';

/// The token counts a provider reported for one probe request.
///
/// The numbers are read from the response body of a successful probe. Only the
/// numbers are kept — never the body itself, so no key and no generated text
/// can reach the usage report.
class ProbeUsage {
  const ProbeUsage({
    this.promptTokens = 0,
    this.completionTokens = 0,
    int? totalTokens,
  }) : totalTokens = totalTokens ?? promptTokens + completionTokens;

  /// A sample that reports nothing.
  static const ProbeUsage empty = ProbeUsage();

  /// Reads the usage block of [body], or returns `null` when there is none.
  ///
  /// The shapes the supported providers use are accepted:
  ///
  /// - OpenAI and friends: `usage.prompt_tokens` / `usage.completion_tokens`
  /// - Gemini: `usageMetadata.promptTokenCount` / `candidatesTokenCount`
  /// - Cohere v2: `usage.tokens.input_tokens` / `usage.tokens.output_tokens`
  ///
  /// A provider that reports nothing usable is answered with `null`, so the
  /// caller writes no row instead of a row of zeros.
  static ProbeUsage? fromResponse(Object? body) {
    final map = _asMap(body);
    if (map == null) return null;

    final usage = map['usage'];
    if (usage != null) {
      final openAi = _readTokens(usage, 'prompt_tokens', 'completion_tokens');
      if (openAi != null) return openAi;

      final cohereNested = _readTokens(
          _asMap(usage)?['tokens'], 'input_tokens', 'output_tokens');
      if (cohereNested != null) return cohereNested;

      final cohereFlat = _readTokens(usage, 'input_tokens', 'output_tokens');
      if (cohereFlat != null) return cohereFlat;
    }

    final gemini = _readTokens(
      map['usageMetadata'],
      'promptTokenCount',
      'candidatesTokenCount',
    );
    if (gemini != null) return gemini;

    return _readTokens(map['tokens'], 'input_tokens', 'output_tokens');
  }

  /// Tokens the provider charged for the request.
  final int promptTokens;

  /// Tokens the provider generated for the request.
  final int completionTokens;

  /// The provider's total, or the sum when it did not report one.
  final int totalTokens;

  /// Whether this sample carries any tokens at all.
  bool get hasTokens =>
      promptTokens > 0 || completionTokens > 0 || totalTokens > 0;

  ProbeUsage operator +(ProbeUsage other) {
    return ProbeUsage(
      promptTokens: promptTokens + other.promptTokens,
      completionTokens: completionTokens + other.completionTokens,
      totalTokens: totalTokens + other.totalTokens,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProbeUsage &&
        other.promptTokens == promptTokens &&
        other.completionTokens == completionTokens &&
        other.totalTokens == totalTokens;
  }

  @override
  int get hashCode => Object.hash(promptTokens, completionTokens, totalTokens);

  @override
  String toString() =>
      'ProbeUsage(prompt: $promptTokens, completion: $completionTokens, '
      'total: $totalTokens)';
}

/// Returns [value] as a map, or `null` when it cannot be one.
Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map) return value.cast<String, dynamic>();
  if (value is String && value.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } on FormatException {
      return null;
    }
  }
  return null;
}

/// Reads the two token counters from [block], or `null` when unusable.
///
/// A counter that is missing, not a number, or below zero makes the whole block
/// unusable: a half-read row would silently under-report the month.
ProbeUsage? _readTokens(Object? block, String promptKey, String completionKey) {
  final map = _asMap(block);
  if (map == null) return null;

  final prompt = _asCount(map[promptKey]);
  final completion = _asCount(map[completionKey]);
  if (prompt == null || completion == null) return null;

  final reported = _asCount(map['total_tokens']);
  final total = reported ?? prompt + completion;
  return ProbeUsage(
    promptTokens: prompt,
    completionTokens: completion,
    totalTokens: total,
  );
}

/// Reads [value] as a non-negative count, or `null` when it is not one.
int? _asCount(Object? value) {
  if (value is int) return value < 0 ? null : value;
  if (value is num) {
    final rounded = value.round();
    return rounded < 0 ? null : rounded;
  }
  if (value is String) {
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) return null;
    return parsed;
  }
  return null;
}
