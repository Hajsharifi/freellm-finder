import 'package:freellm_finder/utils/usage_stats.dart';

/// What the app locally knows about one saved key's health.
///
/// Built only from probes the app itself ran: a successful answer is a
/// usage sample. There is no quota endpoint to ask, so this reports the
/// last success and today's request count instead of inventing a quota.
class KeyHealth {
  const KeyHealth({this.lastSuccessAt, this.requestsToday = 0});

  final DateTime? lastSuccessAt;
  final int requestsToday;

  bool get hasData => lastSuccessAt != null;
}

/// Summarizes [samples] per provider slug, relative to [now] (local day).
Map<String, KeyHealth> keyHealthByProvider(
  List<UsageSample> samples, {
  required DateTime now,
}) {
  final result = <String, KeyHealth>{};
  for (final sample in samples) {
    final previous = result[sample.providerSlug];
    final at = sample.probedAt.toLocal();
    final isToday =
        at.year == now.year && at.month == now.month && at.day == now.day;
    result[sample.providerSlug] = KeyHealth(
      lastSuccessAt:
          previous?.lastSuccessAt == null ||
              sample.probedAt.isAfter(previous!.lastSuccessAt!)
          ? sample.probedAt
          : previous.lastSuccessAt,
      requestsToday: (previous?.requestsToday ?? 0) + (isToday ? 1 : 0),
    );
  }
  return result;
}
