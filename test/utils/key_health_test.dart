import 'package:flutter_test/flutter_test.dart';
import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/utils/key_health.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

UsageSample sample(String slug, DateTime at) =>
    UsageSample(providerSlug: slug, probedAt: at, usage: ProbeUsage.empty);

void main() {
  test('last success and today count per provider', () {
    final now = DateTime(2026, 12, 25, 12);
    final health = keyHealthByProvider([
      sample('groq', DateTime(2026, 12, 24, 9)),
      sample('groq', DateTime(2026, 12, 25, 8)),
      sample('groq', DateTime(2026, 12, 25, 10)),
      sample('gemini', DateTime(2026, 12, 20, 10)),
    ], now: now);
    expect(health['groq']!.requestsToday, 2);
    expect(health['groq']!.lastSuccessAt, DateTime(2026, 12, 25, 10));
    expect(health['gemini']!.requestsToday, 0);
    expect(health['gemini']!.hasData, isTrue);
    expect(health['missing'], isNull);
  });
}
