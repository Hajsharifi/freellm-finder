import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/discovery/live_ranking.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';

const _okResult = ProbeResult(
  ok: true,
  message: 'ok',
  latency: Duration(milliseconds: 600),
);

LiveCandidate _candidate({
  required String providerSlug,
  required String modelId,
  bool ok = true,
  int latencyMs = 600,
  int codingRank = 40,
  int? catalogScore,
}) {
  return LiveCandidate(
    providerSlug: providerSlug,
    providerName: providerSlug,
    modelId: modelId,
    ok: ok,
    latency: Duration(milliseconds: latencyMs),
    codingRank: codingRank,
    catalogScore: catalogScore,
  );
}

void main() {
  group('bestLiveModel', () {
    test('the higher family rank wins', () {
      final best = bestLiveModel([
        _candidate(providerSlug: 'a', modelId: 'weak', codingRank: 20),
        _candidate(providerSlug: 'b', modelId: 'strong', codingRank: 90),
      ]);

      expect(best?.modelId, 'strong');
    });

    test('a failed model is never the best', () {
      final best = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'broken',
          ok: false,
          codingRank: 100,
        ),
        _candidate(providerSlug: 'b', modelId: 'weak', codingRank: 10),
      ]);

      expect(best?.modelId, 'weak');
    });

    test('no live model means no recommendation', () {
      expect(
        bestLiveModel([
          _candidate(
            providerSlug: 'a',
            modelId: 'broken',
            ok: false,
            codingRank: 100,
          ),
        ]),
        isNull,
      );
      expect(bestLiveModel(const []), isNull);
    });

    test('the faster of two equally ranked models wins', () {
      final best = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'slow',
          codingRank: 60,
          latencyMs: 2400,
        ),
        _candidate(
          providerSlug: 'b',
          modelId: 'fast',
          codingRank: 60,
          latencyMs: 300,
        ),
      ]);

      expect(best?.modelId, 'fast');
    });

    test('the catalogue score breaks a tie the family rank cannot', () {
      final best = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'low-score',
          codingRank: 60,
          catalogScore: 70,
        ),
        _candidate(
          providerSlug: 'b',
          modelId: 'high-score',
          codingRank: 60,
          catalogScore: 95,
        ),
      ]);

      expect(best?.modelId, 'high-score');
    });

    test('the winner does not depend on the probe order', () {
      final first = bestLiveModel([
        _candidate(
          providerSlug: 'b',
          modelId: 'second',
          codingRank: 60,
          catalogScore: 95,
        ),
        _candidate(
          providerSlug: 'a',
          modelId: 'first',
          codingRank: 60,
          catalogScore: 95,
        ),
      ]);
      final second = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'first',
          codingRank: 60,
          catalogScore: 95,
        ),
        _candidate(
          providerSlug: 'b',
          modelId: 'second',
          codingRank: 60,
          catalogScore: 95,
        ),
      ]);

      // The same model wins both ways, and it is the alphabetically first one.
      expect(first?.modelId, 'first');
      expect(second?.modelId, 'first');
    });

    test('a model the catalogue never ranked is compared by its family', () {
      final best = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'unranked',
          codingRank: 80,
        ),
        _candidate(
          providerSlug: 'b',
          modelId: 'ranked-low',
          codingRank: 60,
          catalogScore: 70,
        ),
      ]);

      expect(best?.modelId, 'unranked');
    });

    test('quality stays inside 0..100', () {
      final best = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'perfect',
          codingRank: 100,
          catalogScore: 100,
          latencyMs: 0,
        ),
      ]);
      final worst = bestLiveModel([
        _candidate(
          providerSlug: 'a',
          modelId: 'awful',
          codingRank: 0,
          catalogScore: 0,
          latencyMs: 9000,
        ),
      ]);

      expect(best!.quality, 100);
      expect(worst!.quality, 0);
      for (final candidate in <LiveCandidate>[
        _candidate(
          providerSlug: 'a',
          modelId: 'mid',
          codingRank: 50,
          catalogScore: 40,
          latencyMs: 2000,
        ),
      ]) {
        expect(candidate.quality, inInclusiveRange(0, 100));
      }
    });
  });

  group('firstAnsweredModel', () {
    test('the first model that answered is picked', () {
      final pick = firstAnsweredModel([
        _candidate(providerSlug: 'a', modelId: 'broken', ok: false),
        _candidate(providerSlug: 'a', modelId: 'answered', codingRank: 10),
        _candidate(providerSlug: 'b', modelId: 'strong', codingRank: 90),
      ]);

      expect(pick?.modelId, 'answered');
    });

    test('the pick is the order of the run, not the best model', () {
      final pick = firstAnsweredModel([
        _candidate(providerSlug: 'a', modelId: 'answered', codingRank: 5),
        _candidate(providerSlug: 'b', modelId: 'strong', codingRank: 95),
      ]);

      expect(pick?.modelId, 'answered');
    });

    test('no answer means no pick', () {
      expect(
        firstAnsweredModel([
          _candidate(providerSlug: 'a', modelId: 'broken', ok: false),
        ]),
        isNull,
      );
    });
  });

  group('rankLiveModels', () {
    test('the live models come back best first', () {
      final ranked = rankLiveModels([
        _candidate(providerSlug: 'a', modelId: 'weak', codingRank: 20),
        _candidate(providerSlug: 'b', modelId: 'strong', codingRank: 90),
        _candidate(
          providerSlug: 'c',
          modelId: 'broken',
          ok: false,
          codingRank: 100,
        ),
      ]);

      expect(ranked.map((candidate) => candidate.modelId),
          <String>['strong', 'weak']);
    });
  });

  group('candidateFromOutcome', () {
    test('a probe result becomes a candidate', () {
      final candidate = candidateFromOutcome(
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        modelId: 'm',
        result: _okResult,
        codingRank: 70,
        catalogScore: 80,
      );

      expect(candidate.ok, isTrue);
      expect(candidate.latency, const Duration(milliseconds: 600));
      expect(candidate.quality, inInclusiveRange(0, 100));
      expect(candidate.rowId, 'openrouter:m');
    });
  });
}
