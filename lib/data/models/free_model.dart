/// Domain model representing a free model listed on freellm.net.
///
/// Instances are produced by `FreellmHtmlSource.parse` from the server-rendered
/// models table.
class FreeModel {
  const FreeModel({
    required this.rowId,
    required this.providerSlug,
    required this.providerName,
    required this.displayName,
    required this.detailPath,
    this.score,
    this.contextTokens,
    required this.modalities,
    this.rateLimitText,
    required this.noCreditCard,
    required this.verified,
    required this.free,
    this.releasedAt,
    required this.statusText,
  });

  /// Stable identifier for the row.
  ///
  /// This is the model's [detailPath]. When the source page lists the same
  /// detail path more than once, a `#2`, `#3`, ... suffix is appended so the
  /// identifier stays unique.
  final String rowId;

  /// Provider slug as published in the row's `data-provider-slug` attribute.
  final String providerSlug;

  /// Human-readable provider name, e.g. `OpenRouter`.
  final String providerName;

  /// Model name as published in the row's `data-name` attribute.
  final String displayName;

  /// Relative path to the model detail page, e.g.
  /// `/models/openrouter/baidu-ernie-5-5-flash-preview`.
  final String detailPath;

  /// Quality score from `data-score`, when present.
  final int? score;

  /// Context window size in tokens from `data-context`, when present.
  final int? contextTokens;

  /// Modalities/capabilities from `data-modality` (e.g. `text`, `vision`,
  /// `reasoning`). Empty when the row does not declare any.
  final Set<String> modalities;

  /// Rate limit text from the sixth table cell, or `null` when the cell is
  /// empty or shows a placeholder dash.
  final String? rateLimitText;

  /// Whether the model can be used without a credit card (`data-nocard`).
  final bool noCreditCard;

  /// Whether the model was manually verified (`data-verified`).
  final bool verified;

  /// Whether the model is free (`data-free`).
  final bool free;

  /// Release date from `data-released` (epoch milliseconds), or `null` when
  /// the source reports `0`/no date.
  final DateTime? releasedAt;

  /// Status badge text from the last table cell, e.g. `Online`.
  final String statusText;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FreeModel &&
          runtimeType == other.runtimeType &&
          rowId == other.rowId &&
          providerSlug == other.providerSlug &&
          providerName == other.providerName &&
          displayName == other.displayName &&
          detailPath == other.detailPath &&
          score == other.score &&
          contextTokens == other.contextTokens &&
          _setEquals(modalities, other.modalities) &&
          rateLimitText == other.rateLimitText &&
          noCreditCard == other.noCreditCard &&
          verified == other.verified &&
          free == other.free &&
          releasedAt == other.releasedAt &&
          statusText == other.statusText;

  @override
  int get hashCode => Object.hash(
        rowId,
        providerSlug,
        providerName,
        displayName,
        detailPath,
        score,
        contextTokens,
        Object.hashAllUnordered(modalities),
        rateLimitText,
        noCreditCard,
        verified,
        free,
        releasedAt,
        statusText,
      );

  @override
  String toString() =>
      'FreeModel(rowId: $rowId, providerSlug: $providerSlug, '
      'providerName: $providerName, displayName: $displayName, '
      'detailPath: $detailPath, score: $score, contextTokens: $contextTokens, '
      'modalities: $modalities, rateLimitText: $rateLimitText, '
      'noCreditCard: $noCreditCard, verified: $verified, free: $free, '
      'releasedAt: $releasedAt, statusText: $statusText)';

  static bool _setEquals<T>(Set<T> a, Set<T> b) {
    if (a.length != b.length) return false;
    for (final value in a) {
      if (!b.contains(value)) return false;
    }
    return true;
  }
}
