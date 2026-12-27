import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/discovery/model_stability.dart';

HistoryPoint point({
  String slug = 'groq',
  String model = 'm1',
  bool ok = true,
  int latency = 500,
  String? error,
  required DateTime at,
}) => HistoryPoint(
  providerSlug: slug,
  modelId: model,
  ok: ok,
  latencyMs: latency,
  errorKind: error,
  probedAt: at,
);

void main() {
  final now = DateTime(2026, 12, 27, 12);

  group('stabilityByModel', () {
    test('computes share and mean latency of answering probes', () {
      final stats = stabilityByModel([
        point(at: now.subtract(const Duration(days: 1)), latency: 400),
        point(at: now.subtract(const Duration(days: 2)), latency: 600),
        point(
          at: now.subtract(const Duration(days: 3)),
          ok: false,
          latency: 9000,
          error: 'http-429',
        ),
        // Outside the 7-day window: ignored.
        point(at: now.subtract(const Duration(days: 20))),
      ], now: now);
      final m1 = stats['groq:m1']!;
      expect(m1.tests, 3);
      expect(m1.passed, 2);
      expect(m1.stability, closeTo(2 / 3, 0.001));
      expect(m1.avgLatencyMs, 500);
    });

    test('no answering probe means no average latency', () {
      final stats = stabilityByModel([
        point(at: now, ok: false, error: 'timeout'),
      ], now: now);
      expect(stats['groq:m1']!.stability, 0);
      expect(stats['groq:m1']!.avgLatencyMs, isNull);
    });
  });

  group('modelDeathNotices', () {
    test('alive then failing is a death notice with the error class', () {
      final notices = modelDeathNotices([
        point(at: now.subtract(const Duration(days: 2))),
        point(
          at: now.subtract(const Duration(hours: 1)),
          ok: false,
          error: 'http-429',
        ),
      ], now: now);
      expect(notices, hasLength(1));
      expect(notices.single.errorKind, 'http-429');
    });

    test('never alive is not dead; recovered is not dead; old news hidden', () {
      expect(
        modelDeathNotices([
          point(at: now, ok: false, error: 'timeout'),
        ], now: now),
        isEmpty,
      );
      expect(
        modelDeathNotices([
          point(
            at: now.subtract(const Duration(days: 1)),
            ok: false,
            error: 'timeout',
          ),
          point(at: now),
        ], now: now),
        isEmpty,
      );
      expect(
        modelDeathNotices([
          point(at: now.subtract(const Duration(days: 20))),
          point(
            at: now.subtract(const Duration(days: 19)),
            ok: false,
            error: 'timeout',
          ),
        ], now: now),
        isEmpty,
      );
    });
  });

  group('bestModelNow', () {
    BestModelCandidate candidate({
      String slug = 'groq',
      String model = 'm1',
      int latency = 500,
      int rank = 80,
      double? stability,
      double? quality,
    }) => BestModelCandidate(
      providerSlug: slug,
      providerName: slug,
      modelId: model,
      latencyMs: latency,
      codingRank: rank,
      stability: stability,
      qualityScore: quality,
    );

    test('quality beats family rank; stability breaks quality ties', () {
      final best = bestModelNow([
        candidate(model: 'ranked', rank: 90, stability: 1),
        candidate(model: 'evaluated', rank: 40, stability: 1, quality: 0.95),
      ]);
      expect(best!.modelId, 'evaluated');

      final stable = bestModelNow([
        candidate(model: 'flaky', quality: 0.9, stability: 0.3),
        candidate(model: 'steady', quality: 0.9, stability: 1),
      ]);
      expect(stable!.modelId, 'steady');
    });

    test('missing history is neutral, empty list is null', () {
      expect(bestModelNow(const []), isNull);
      final best = bestModelNow([candidate()]);
      expect(best, isNotNull);
      expect(best!.score, greaterThan(0));
    });
  });
}
