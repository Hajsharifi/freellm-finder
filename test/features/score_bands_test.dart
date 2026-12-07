import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/features/home/score_bands.dart';

void main() {
  group('scoreBandOf', () {
    test('the bands are the same for every model', () {
      expect(scoreBandOf(85), ScoreBand.excellent);
      expect(scoreBandOf(70), ScoreBand.good);
      expect(scoreBandOf(50), ScoreBand.fair);
      expect(scoreBandOf(49), ScoreBand.low);
      expect(scoreBandOf(100), ScoreBand.excellent);
      expect(scoreBandOf(0), ScoreBand.low);
    });

    test('a model without a score has its own band', () {
      expect(scoreBandOf(null), ScoreBand.unknown);
    });
  });

  test('every band has a Persian label', () {
    for (final band in ScoreBand.values) {
      expect(scoreBandLabel(band), isNotEmpty);
    }
  });

  test('a score is written in Persian digits', () {
    expect(formatScore(85), '۸۵');
    expect(formatScore(7), '۷');
    expect(formatScore(null), '—');
  });
}
