import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// The key of the dashboard tile that counts the saved API keys.
const ValueKey<String> dashboardKeysTileKey =
    ValueKey<String>('dashboard-keys');

/// The key of the dashboard tile that shows when the last test ran.
const ValueKey<String> dashboardLastTestTileKey =
    ValueKey<String>('dashboard-last-test');

/// The key of the dashboard tile that counts the models that answered.
const ValueKey<String> dashboardLiveModelsTileKey =
    ValueKey<String>('dashboard-live-models');

/// The status strip of the home screen.
///
/// It answers the three questions the user has when the app opens: how many
/// keys are stored, when the last test ran, and how many models answered. The
/// freshness of the catalogue sits under them, because a stale catalogue makes
/// every number above it old.
class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(catalogProvider).valueOrNull;
    final keyCount = ref.watch(savedKeyCountProvider).valueOrNull ?? 0;
    final lastProbe = ref.watch(lastProbeProvider).valueOrNull;
    final liveCount = ref.watch(liveModelCountProvider).valueOrNull ?? 0;

    final lastProbeAt = lastProbe?.probedAt;
    final isStale = snapshot?.isStale ?? false;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: _StatTile(
                    key: dashboardKeysTileKey,
                    label: StringsFa.savedKeysCount,
                    value: '$keyCount',
                  ),
                ),
                const SizedBox(width: 8),
                // The date of the last test is wider than a count, so this
                // tile gets twice the room of the two beside it.
                Expanded(
                  flex: 2,
                  child: _StatTile(
                    key: dashboardLastTestTileKey,
                    label: StringsFa.lastTested,
                    value: lastProbeAt == null
                        ? StringsFa.neverTested
                        : formatDateTime(lastProbeAt),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: _StatTile(
                    key: dashboardLiveModelsTileKey,
                    label: StringsFa.liveModelsAnswered,
                    value: '$liveCount',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // The privacy note is part of the dashboard, not of a settings
            // page the user may never open: the promise is worth making before
            // the first run, not after it.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_outline, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    StringsFa.privacyNote,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Freshness(
              isStale: isStale,
              updatedAt: snapshot?.sourceUpdatedAt,
              reason: snapshot?.staleReason,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => context.go('/live?run=1'),
              icon: const Icon(Icons.bolt),
              label: const Text(StringsFa.testAllKeys),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number of the dashboard with its label.
class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.label,
    required this.value,
  });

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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// The freshness of the catalogue the dashboard is built on.
class _Freshness extends StatelessWidget {
  const _Freshness({
    required this.isStale,
    required this.updatedAt,
    required this.reason,
  });

  final bool isStale;
  final DateTime? updatedAt;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isStale ? theme.colorScheme.error : theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isStale ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                isStale ? StringsFa.staleData : StringsFa.catalogFresh,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (updatedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${StringsFa.lastUpdated}: ${formatDateTime(updatedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (isStale && reason != null && reason!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              reason!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
