/// Stability, death notices and the «بهترین مدل الان» ranking, computed
/// from the live-test history the app stores locally.
///
/// Everything here is a pure function of history points so it can be unit
/// tested without a database or a network.
library;

/// One stored live-test outcome for one provider/model.
class HistoryPoint {
  const HistoryPoint({
    required this.providerSlug,
    required this.modelId,
    required this.ok,
    required this.latencyMs,
    required this.probedAt,
    this.errorKind,
  });

  final String providerSlug;
  final String modelId;
  final bool ok;
  final int latencyMs;

  /// Error class of a failed probe (`http-429`, `timeout`, …), else null.
  final String? errorKind;
  final DateTime probedAt;

  String get key => '$providerSlug:$modelId';
}

/// How one model behaved over a recent window.
class StabilityStats {
  const StabilityStats({
    required this.tests,
    required this.passed,
    required this.avgLatencyMs,
    required this.lastOkAt,
    required this.lastTestedAt,
  });

  /// Probes in the window.
  final int tests;

  /// Probes that answered.
  final int passed;

  /// Mean latency of the probes that answered; null when none did.
  final int? avgLatencyMs;

  final DateTime? lastOkAt;
  final DateTime? lastTestedAt;

  /// Share of probes that answered, 0..1. Null with no probes.
  double? get stability => tests == 0 ? null : passed / tests;
}

/// Per-model stability over the last [windowDays] days, keyed by
/// `providerSlug:modelId`.
Map<String, StabilityStats> stabilityByModel(
  List<HistoryPoint> points, {
  required DateTime now,
  int windowDays = 7,
}) {
  final since = now.subtract(Duration(days: windowDays));
  final grouped = <String, List<HistoryPoint>>{};
  for (final point in points) {
    if (point.probedAt.isBefore(since)) continue;
    grouped.putIfAbsent(point.key, () => []).add(point);
  }
  return {
    for (final entry in grouped.entries) entry.key: _statsOf(entry.value),
  };
}

StabilityStats _statsOf(List<HistoryPoint> points) {
  final passedPoints = points.where((p) => p.ok).toList();
  DateTime? lastOkAt;
  DateTime? lastTestedAt;
  for (final point in points) {
    if (lastTestedAt == null || point.probedAt.isAfter(lastTestedAt)) {
      lastTestedAt = point.probedAt;
    }
    if (point.ok && (lastOkAt == null || point.probedAt.isAfter(lastOkAt))) {
      lastOkAt = point.probedAt;
    }
  }
  return StabilityStats(
    tests: points.length,
    passed: passedPoints.length,
    avgLatencyMs: passedPoints.isEmpty
        ? null
        : passedPoints.fold<int>(0, (sum, p) => sum + p.latencyMs) ~/
              passedPoints.length,
    lastOkAt: lastOkAt,
    lastTestedAt: lastTestedAt,
  );
}

/// A model that used to answer and whose latest probe failed.
class ModelDeathNotice {
  const ModelDeathNotice({
    required this.providerSlug,
    required this.modelId,
    required this.errorKind,
    required this.lastOkAt,
    required this.failedAt,
  });

  final String providerSlug;
  final String modelId;

  /// Error class of the failing probe, when known.
  final String? errorKind;

  /// When the model last answered.
  final DateTime lastOkAt;

  /// When the failing probe ran.
  final DateTime failedAt;

  String get key => '$providerSlug:$modelId';
}

/// Models that died: the latest probe failed, an earlier probe within
/// [windowDays] answered, and the failure is recent.
///
/// A model that never answered is not "dead", it was never alive; a model
/// whose failure is old news is not shown again. Newest failure first.
List<ModelDeathNotice> modelDeathNotices(
  List<HistoryPoint> points, {
  required DateTime now,
  int windowDays = 7,
}) {
  final since = now.subtract(Duration(days: windowDays));
  final grouped = <String, List<HistoryPoint>>{};
  for (final point in points) {
    grouped.putIfAbsent(point.key, () => []).add(point);
  }
  final notices = <ModelDeathNotice>[];
  for (final entry in grouped.entries) {
    final sorted = [...entry.value]
      ..sort((a, b) => b.probedAt.compareTo(a.probedAt));
    final latest = sorted.first;
    if (latest.ok || latest.probedAt.isBefore(since)) continue;
    DateTime? lastOkAt;
    for (final point in sorted.skip(1)) {
      if (point.ok && !point.probedAt.isBefore(since)) {
        lastOkAt = point.probedAt;
        break;
      }
    }
    if (lastOkAt == null) continue;
    notices.add(
      ModelDeathNotice(
        providerSlug: latest.providerSlug,
        modelId: latest.modelId,
        errorKind: latest.errorKind,
        lastOkAt: lastOkAt,
        failedAt: latest.probedAt,
      ),
    );
  }
  notices.sort((a, b) => b.failedAt.compareTo(a.failedAt));
  return notices;
}

/// One live model as the «بهترین مدل الان» ranking sees it.
class BestModelCandidate {
  const BestModelCandidate({
    required this.providerSlug,
    required this.providerName,
    required this.modelId,
    required this.latencyMs,
    required this.codingRank,
    this.stability,
    this.avgLatencyMs,
    this.qualityScore,
  });

  final String providerSlug;
  final String providerName;
  final String modelId;

  /// Latency of the latest answering probe.
  final int latencyMs;

  /// Family rank 0..100, the quality fallback before an eval exists.
  final int codingRank;

  /// Share of recent probes that answered, 0..1; null when untested.
  final double? stability;

  /// Mean answering latency over recent days; null when unknown.
  final int? avgLatencyMs;

  /// Persian quality-eval score 0..1; null means «سنجیده نشده».
  final double? qualityScore;

  String get key => '$providerSlug:$modelId';

  /// Combined score 0..100: quality weighs most, then stability, then
  /// speed. A missing quality score falls back to the family rank and a
  /// missing stability counts as neutral, so a freshly tested model is
  /// neither crowned nor buried for having no history yet.
  double get score {
    final quality = qualityScore ?? (codingRank / 100);
    final stable = stability ?? 0.5;
    final latency = avgLatencyMs ?? latencyMs;
    final speed = latency <= 0
        ? 1.0
        : (1 - latency / 3000).clamp(0.0, 1.0).toDouble();
    return 100 * (0.45 * quality + 0.30 * stable + 0.25 * speed);
  }
}

/// The recommended model right now, or null when nothing answered.
///
/// Deterministic: higher score, then lower latency, then key order.
BestModelCandidate? bestModelNow(List<BestModelCandidate> candidates) {
  if (candidates.isEmpty) return null;
  final sorted = [...candidates]
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byLatency = a.latencyMs.compareTo(b.latencyMs);
      if (byLatency != 0) return byLatency;
      return a.key.compareTo(b.key);
    });
  return sorted.first;
}
