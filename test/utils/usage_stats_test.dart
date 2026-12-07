import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/probe/probe_usage.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

UsageSample _sample({
  required String providerSlug,
  required DateTime probedAt,
  int prompt = 0,
  int completion = 0,
}) {
  return UsageSample(
    providerSlug: providerSlug,
    probedAt: probedAt,
    usage: ProbeUsage(promptTokens: prompt, completionTokens: completion),
  );
}

void main() {
  group('summarizeUsage', () {
    test('adds every counter and counts the requests', () {
      final summary = summarizeUsage([
        _sample(
          providerSlug: 'openrouter',
          probedAt: DateTime(2026, 12, 1, 9),
          prompt: 10,
          completion: 5,
        ),
        _sample(
          providerSlug: 'gemini',
          probedAt: DateTime(2026, 12, 1, 11),
          prompt: 2,
          completion: 1,
        ),
      ]);

      expect(summary.requests, 2);
      expect(summary.promptTokens, 12);
      expect(summary.completionTokens, 6);
      expect(summary.totalTokens, 18);
    });

    test('an empty list has an empty summary', () {
      expect(summarizeUsage(const []), UsageSummary.empty);
    });

    test('samples of one provider are separated from the rest', () {
      final summary = summarizeUsage(
        [
          _sample(
            providerSlug: 'openrouter',
            probedAt: DateTime(2026, 12, 1, 9),
            prompt: 3,
          ),
          _sample(
            providerSlug: 'gemini',
            probedAt: DateTime(2026, 12, 1, 9),
            prompt: 4,
          ),
        ],
        providerSlug: 'openrouter',
      );

      expect(summary.requests, 1);
      expect(summary.totalTokens, 3);
    });
  });

  group('bucketUsage', () {
    test('groups the samples by calendar day', () {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      final buckets = bucketUsage([
        _sample(
          providerSlug: 'g',
          probedAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 6),
          prompt: 3,
        ),
        _sample(
          providerSlug: 'g',
          probedAt: DateTime(today.year, today.month, today.day, 20),
          prompt: 4,
        ),
        _sample(
          providerSlug: 'g',
          probedAt: DateTime(today.year, today.month, today.day, 23),
          prompt: 5,
        ),
      ], period: UsagePeriod.day);

      expect(buckets, hasLength(2));
      // The newest bucket comes first: the user reads the list top-down.
      expect(buckets.first.periodStart.year, today.year);
      expect(buckets.first.periodStart.day, today.day);
      expect(buckets.first.summary.requests, 2);
      expect(buckets.first.summary.totalTokens, 9);
      expect(buckets.last.summary.requests, 1);
      expect(buckets.last.summary.totalTokens, 3);
    });

    test('groups the samples by calendar month', () {
      final buckets = bucketUsage([
        _sample(
          providerSlug: 'g',
          probedAt: DateTime(2026, 11, 30, 23, 59),
          prompt: 1,
        ),
        _sample(
          providerSlug: 'g',
          probedAt: DateTime(2026, 12, 1, 0, 1),
          prompt: 2,
        ),
      ], period: UsagePeriod.month);

      expect(buckets, hasLength(2));
      expect(buckets.first.periodStart.month, 12);
      expect(buckets.last.periodStart.month, 11);
      expect(buckets.first.summary.totalTokens, 2);
      expect(buckets.last.summary.totalTokens, 1);
    });

    test('an empty bucket with zero activity is still reported', () {
      final today = DateTime.now();
      final buckets = bucketUsage(
        [
          _sample(
            providerSlug: 'g',
            probedAt: DateTime(today.year, today.month, today.day, 9),
            prompt: 1,
          ),
        ],
        period: UsagePeriod.day,
        // Three days with no probes still show as zero rows: a missing day is
        // indistinguishable from a failed day otherwise.
        intervals: 3,
      );

      expect(buckets, hasLength(3));
      expect(buckets.first.summary.requests, 1);
      expect(buckets[1].summary, UsageSummary.empty);
      expect(buckets[2].summary, UsageSummary.empty);
    });

    test('the buckets stay ordered newest first', () {
      final start = DateTime(2026, 12, 1);
      final buckets = bucketUsage(
        [
          _sample(
            providerSlug: 'g',
            probedAt: start.add(const Duration(days: 2)),
            prompt: 1,
          ),
          _sample(
            providerSlug: 'g',
            probedAt: start,
            prompt: 1,
          ),
        ],
        period: UsagePeriod.day,
        intervals: 3,
      );

      final days = buckets.map((bucket) => bucket.periodStart.day).toList();
      expect(days, [
        start.add(const Duration(days: 2)).day,
        start.add(const Duration(days: 1)).day,
        start.day
      ]);
    });
  });

  group('UsageSummary', () {
    test('the month bucket is the sum of the days', () {
      final buckets = bucketUsage(
        [
          _sample(
            providerSlug: 'g',
            probedAt: DateTime(2026, 12, 3, 9),
            prompt: 1,
            completion: 2,
          ),
          _sample(
            providerSlug: 'g',
            probedAt: DateTime(2026, 12, 3, 18),
            prompt: 3,
            completion: 4,
          ),
        ],
        period: UsagePeriod.month,
      );

      expect(buckets, hasLength(1));
      expect(buckets.first.periodStart, DateTime(2026, 12, 1));
      expect(buckets.first.summary.promptTokens, 4);
      expect(buckets.first.summary.completionTokens, 6);
      expect(buckets.first.summary.requests, 2);
    });

    test('adding two summaries adds every counter', () {
      const left = UsageSummary(
        requests: 3,
        promptTokens: 10,
        completionTokens: 4,
        totalTokens: 14,
      );
      const right = UsageSummary(
        requests: 1,
        promptTokens: 2,
        completionTokens: 1,
        totalTokens: 3,
      );

      final sum = left + right;

      expect(sum.requests, 4);
      expect(sum.promptTokens, 12);
      expect(sum.completionTokens, 5);
      expect(sum.totalTokens, 17);
    });

    test('a day bucket knows its next day', () {
      final start = DateTime(2026, 12, 1);
      final bucket = UsageBucket(
        period: UsagePeriod.day,
        periodStart: start,
        summary: UsageSummary.empty,
      );

      expect(bucket.nextPeriodStart, DateTime(2026, 12, 2));
    });
  });

  group('formatUsage', () {
    test('a token count is grouped in thousands', () {
      expect(formatTokenCount(0), '۰');
      expect(formatTokenCount(17), '۱۷');
      expect(formatTokenCount(1234), '۱٬۲۳۴');
    });
  });
}
