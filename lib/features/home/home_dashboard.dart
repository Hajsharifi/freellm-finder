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

/// "Run green" accent from the ui-ux-pro-max Developer Tool palette
/// (#22C55E on slate). Darkened in light mode and lightened in dark mode so
/// text on it keeps a readable contrast in both themes.
Color _runGreen(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

/// The status strip of the home screen.
///
/// It answers the three questions the user has when the app opens: how many
/// keys are stored, when the last test ran, and how many models answered. The
/// freshness of the catalogue sits under them, because a stale catalogue makes
/// every number above it old.
///
/// Redesigned with the ui-ux-pro-max skill (style: minimalism + accessible,
/// rtl_level=full; colour: Developer Tool / IDE slate with a run-green
/// accent): the three numbers are bento cells with icon chips, the live
/// count carries the accent, and the primary action is a full-height
/// 52dp button. Visual only; data and navigation are unchanged.
class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final snapshot = ref.watch(catalogProvider).valueOrNull;
    final keyCount = ref.watch(savedKeyCountProvider).valueOrNull ?? 0;
    final lastProbe = ref.watch(lastProbeProvider).valueOrNull;
    final liveCount = ref.watch(liveModelCountProvider).valueOrNull ?? 0;

    final lastProbeAt = lastProbe?.probedAt;
    final isStale = snapshot?.isStale ?? false;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    icon: Icons.key_outlined,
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
                    icon: Icons.schedule_outlined,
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
                    icon: Icons.bolt_outlined,
                    label: StringsFa.liveModelsAnswered,
                    value: '$liveCount',
                    accent: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // The privacy note is part of the dashboard, not of a settings
            // page the user may never open: the promise is worth making before
            // the first run, not after it.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    StringsFa.privacyNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Freshness(
              isStale: isStale,
              updatedAt: snapshot?.sourceUpdatedAt,
              reason: snapshot?.staleReason,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.go('/live?run=1'),
              icon: const Icon(Icons.bolt),
              label: const Text(StringsFa.testAllKeys),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number of the dashboard with its label, as a bento cell.
class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// The live-models cell carries the run-green accent: it is the number
  /// that says the app is working right now.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = _runGreen(context);
    final background = accent
        ? green.withValues(alpha: 0.14)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);
    final iconColor = accent ? green : theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 10),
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
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: accent ? green : null,
            ),
          ),
        ],
      ),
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
    final color = isStale ? theme.colorScheme.error : _runGreen(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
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
      ),
    );
  }
}
