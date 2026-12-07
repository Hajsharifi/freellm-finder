import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/usage_stats.dart';

/// The local usage report.
///
/// The numbers come from the responses the app already made: every successful
/// test writes one row with the tokens the provider reported, and this screen
/// adds them up per provider and per period. Nothing leaves the device.
class UsageScreen extends ConsumerStatefulWidget {
  const UsageScreen({super.key});

  @override
  ConsumerState<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends ConsumerState<UsageScreen> {
  UsagePeriod _period = UsagePeriod.day;

  @override
  Widget build(BuildContext context) {
    final samplesAsync = ref.watch(usageSamplesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.usageStats)),
      body: samplesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const _UsageEmpty(),
        data: (samples) {
          if (samples.isEmpty) return const _UsageEmpty();

          final buckets = bucketUsage(samples, period: _period, intervals: 7);
          final summary = summarizeUsage(samples);

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(usageSamplesProvider),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: buckets.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PeriodToggle(
                      period: _period,
                      onChanged: (value) => setState(() => _period = value),
                    ),
                  );
                }
                if (index == 1) {
                  return _SummaryCard(
                    summary: summary,
                    providers: samples
                        .map((sample) => sample.providerSlug)
                        .toSet()
                        .length,
                    period: _period,
                  );
                }
                final bucket = buckets[index - 2];
                return _BucketTile(bucket: bucket);
              },
            ),
          );
        },
      ),
    );
  }
}

class _UsageEmpty extends StatelessWidget {
  const _UsageEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.query_stats_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(StringsFa.usageEmpty, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              StringsFa.usageEmptyHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.period, required this.onChanged});

  final UsagePeriod period;
  final ValueChanged<UsagePeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<UsagePeriod>(
      segments: const <ButtonSegment<UsagePeriod>>[
        ButtonSegment<UsagePeriod>(
          value: UsagePeriod.day,
          label: Text(StringsFa.usagePerDay),
        ),
        ButtonSegment<UsagePeriod>(
          value: UsagePeriod.month,
          label: Text(StringsFa.usagePerMonth),
        ),
      ],
      selected: <UsagePeriod>{period},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.summary,
    required this.providers,
    required this.period,
  });

  final UsageSummary summary;
  final int providers;
  final UsagePeriod period;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final periodLabel = period == UsagePeriod.day
        ? StringsFa.usagePerDay
        : StringsFa.usagePerMonth;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$periodLabel (بر پایهٔ $providers پرووایدر)',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _Counter(
                    label: StringsFa.usageRequests,
                    value: formatTokenCount(summary.requests),
                  ),
                ),
                Expanded(
                  child: _Counter(
                    label: StringsFa.usageTokens,
                    value: formatTokenCount(summary.totalTokens),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BucketTile extends StatelessWidget {
  const _BucketTile({required this.bucket});

  final UsageBucket bucket;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmpty = bucket.summary == UsageSummary.empty;

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      title: Text(
        formatBucketPeriod(bucket),
        style: theme.textTheme.bodyMedium,
      ),
      trailing: Text(
        isEmpty
            ? '—'
            : '${formatTokenCount(bucket.summary.requests)} '
                '${StringsFa.usageRequests} · '
                '${formatTokenCount(bucket.summary.totalTokens)} '
                '${StringsFa.usageTokens}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: isEmpty
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}
