import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

/// Reads a stored usage row as the sample the statistics understand.
///
/// The database never stores a key, a URL or a response body, so the
/// conversion is a plain copy of the three counters.
UsageSample usageSampleOfRow(UsageSampleRow row) {
  return UsageSample(
    providerSlug: row.providerSlug,
    probedAt: row.probedAt,
    usage: ProbeUsage(
      promptTokens: row.promptTokens,
      completionTokens: row.completionTokens,
      totalTokens: row.totalTokens,
    ),
  );
}

/// Reads [rows] as the samples the statistics understand.
List<UsageSample> usageSamplesOfRows(Iterable<UsageSampleRow> rows) {
  return rows.map(usageSampleOfRow).toList(growable: false);
}
