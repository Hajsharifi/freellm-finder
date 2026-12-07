import 'package:freellm_finder/probe/probe_adapter.dart';

/// One model that answered, with everything the recommendation needs.
///
/// The candidate is built from the run itself: the provider, the model, the
/// latency the provider answered with, and the two quality signals the app
/// already holds — the coding rank of the model family and the catalogue score.
class LiveCandidate {
  const LiveCandidate({
    required this.providerSlug,
    required this.providerName,
    required this.modelId,
    required this.ok,
    required this.latency,
    required this.codingRank,
    this.catalogScore,
  });

  /// The provider that holds the key that worked.
  final String providerSlug;

  /// The provider name shown to the user.
  final String providerName;

  /// The model id the provider answered with.
  final String modelId;

  /// Whether the provider answered at all.
  final bool ok;

  /// How long the model took to answer.
  final Duration latency;

  /// The rank of the model family, 0..100.
  final int codingRank;

  /// The score of the catalogue entry, when the model is in the catalogue.
  final int? catalogScore;

  /// How good this model looks, 0..100.
  ///
  /// The three signals are weighted by how much they say about the experience
  /// the user will have: the family rank and the catalogue score are about
  /// quality, the latency is about the feel of using it. A score the catalogue
  /// does not have falls back to the family rank, so a model the catalogue has
  /// never ranked is not silently demoted to zero.
  double get quality {
    if (!ok) return 0;
    final known = catalogScore ?? codingRank;
    final qualityPart = 0.55 * codingRank + 0.30 * known;
    final latencyPart = 0.15 * _latencyScore;
    final value = qualityPart + latencyPart;
    if (value > 100) return 100;
    if (value < 0) return 0;
    return value;
  }

  /// The identity of the model across providers.
  ///
  /// Custom providers use the slug of the provider, so the same model id under
  /// two custom providers stays two candidates rather than one.
  String get rowId => '$providerSlug:$modelId';

  double get _latencyScore {
    final milliseconds = latency.inMilliseconds;
    if (milliseconds <= 0) return 100;
    // Three seconds of waiting reads as broken in a terminal tool.
    final free = 100 - (milliseconds / 30);
    if (free <= 0) return 0;
    if (free >= 100) return 100;
    return free;
  }
}

/// The best live model of a run, or `null` when none answered.
///
/// The order is deterministic so the same run always recommends the same model:
/// the higher quality wins, then the lower latency, then the provider and model
/// ids alphabetically. Without the last rule the winner would depend on the
/// order the providers happened to be probed in.
LiveCandidate? bestLiveModel(List<LiveCandidate> candidates) {
  LiveCandidate? best;
  for (final candidate in candidates) {
    if (!candidate.ok) continue;
    if (best == null || _isBetter(candidate, best)) best = candidate;
  }
  return best;
}

/// The first model that answered, in the order it was probed.
///
/// This is the auto-pick: the user does not want the best model on paper, they
/// want the one they can start using right now.
LiveCandidate? firstAnsweredModel(List<LiveCandidate> candidates) {
  for (final candidate in candidates) {
    if (candidate.ok) return candidate;
  }
  return null;
}

/// Orders the live models newest-first by how well they are expected to work.
List<LiveCandidate> rankLiveModels(List<LiveCandidate> candidates) {
  final live = candidates.where((candidate) => candidate.ok).toList();
  live.sort(_compare);
  return live;
}

bool _isBetter(LiveCandidate left, LiveCandidate right) =>
    _compare(left, right) < 0;

/// Orders [left] before [right] when it is the better recommendation.
int _compare(LiveCandidate left, LiveCandidate right) {
  final byQuality = right.quality.compareTo(left.quality);
  if (byQuality != 0) return byQuality;
  final byLatency =
      left.latency.inMilliseconds.compareTo(right.latency.inMilliseconds);
  if (byLatency != 0) return byLatency;
  return left.rowId.compareTo(right.rowId);
}

/// The tokens a probe response carries, as a candidate's quality signal.
///
/// The helper exists so a probe result can be turned into a candidate in one
/// step from either the single-provider test or the all-keys run.
LiveCandidate candidateFromOutcome({
  required String providerSlug,
  required String providerName,
  required String modelId,
  required ProbeResult result,
  required int codingRank,
  int? catalogScore,
}) {
  return LiveCandidate(
    providerSlug: providerSlug,
    providerName: providerName,
    modelId: modelId,
    ok: result.ok,
    latency: result.latency,
    codingRank: codingRank,
    catalogScore: catalogScore,
  );
}
