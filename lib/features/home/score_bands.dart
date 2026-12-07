import 'package:flutter/material.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/utils/fa_digits.dart';

/// How good a catalogue score is, in words.
///
/// A bare number says nothing to someone who has not read the scoring rules:
/// "۸۵" and "۶۰" look like two numbers until you know where the bands are. The
/// bands are the same for every provider, so one function decides them all.
enum ScoreBand {
  /// Excellent: 85 and above.
  excellent,

  /// Good: 70 to 84.
  good,

  /// Middling: 50 to 69.
  fair,

  /// Low: below 50.
  low,

  /// No score at all, which is a different claim from a low one.
  unknown,
}

/// The band of [score], or [ScoreBand.unknown] when there is no score.
ScoreBand scoreBandOf(int? score) {
  if (score == null) return ScoreBand.unknown;
  if (score >= 85) return ScoreBand.excellent;
  if (score >= 70) return ScoreBand.good;
  if (score >= 50) return ScoreBand.fair;
  return ScoreBand.low;
}

/// The Persian label of [band].
String scoreBandLabel(ScoreBand band) {
  switch (band) {
    case ScoreBand.excellent:
      return StringsFa.scoreBandExcellent;
    case ScoreBand.good:
      return StringsFa.scoreBandGood;
    case ScoreBand.fair:
      return StringsFa.scoreBandFair;
    case ScoreBand.low:
      return StringsFa.scoreBandLow;
    case ScoreBand.unknown:
      return StringsFa.scoreBandUnknown;
  }
}

/// The score written in Persian digits, or an em dash when there is none.
String formatScore(int? score) {
  if (score == null) return '—';
  return faDigits('$score');
}

/// The colour a score of [band] is shown in.
///
/// The bands are also colours: the user scanning a list of two hundred models
/// reads colour first and number second.
Color scoreBandColor(BuildContext context, ScoreBand band) {
  final scheme = Theme.of(context).colorScheme;
  switch (band) {
    case ScoreBand.excellent:
      return scheme.primary;
    case ScoreBand.good:
      return scheme.secondary;
    case ScoreBand.fair:
      return scheme.tertiary;
    case ScoreBand.low:
      return scheme.error;
    case ScoreBand.unknown:
      return scheme.onSurfaceVariant;
  }
}
