import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/db/app_database.dart' show ProbeRow;
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/compare/compare_screen.dart';
import 'package:freellm_finder/features/home/score_bands.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// A single model row in the home catalog list.
class ModelTile extends ConsumerWidget {
  const ModelTile({super.key, required this.model});

  final FreeModel model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final score = model.score;
    final probe = ref.watch(latestProbesProvider).valueOrNull?[model.rowId];
    final isNew =
        ref.watch(newModelIdsProvider).valueOrNull?.contains(model.rowId) ??
            false;
    final isFavorite =
        ref.watch(favoritesProvider).valueOrNull?.contains(model.rowId) ??
            false;
    final isComparing =
        ref.watch(compareSelectionProvider).rowIds.contains(model.rowId);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        onTap: () => context.push(
          '/model/${Uri.encodeComponent(model.rowId)}',
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer
                          .withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.smart_toy_outlined,
                      size: 22,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          model.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          model.providerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (score != null) ...[
                    const SizedBox(width: 8),
                    _ScoreBadge(score: score),
                  ],
                  IconButton(
                    tooltip: isComparing
                        ? StringsFa.removeFromCompare
                        : StringsFa.addToCompare,
                    onPressed: () => ref
                        .read(compareSelectionProvider.notifier)
                        .toggle(model.rowId),
                    icon: Icon(
                      isComparing
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: isComparing
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    tooltip: isFavorite
                        ? StringsFa.removeFavorite
                        : StringsFa.addFavorite,
                    onPressed: () =>
                        ref.read(databaseProvider).toggleFavorite(model.rowId),
                    icon: Icon(
                      isFavorite ? Icons.star : Icons.star_border,
                      color: isFavorite
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isNew)
                    const _MetaChip(
                      icon: Icons.fiber_new,
                      label: StringsFa.newBadge,
                      highlighted: true,
                    ),
                  if (probe != null) _ProbeBadge(probe: probe),
                  if (model.contextTokens != null)
                    _MetaChip(
                      icon: Icons.memory,
                      label: formatContextTokens(model.contextTokens),
                    ),
                  for (final modality in _orderedModalities())
                    _MetaChip(label: StringsFa.modalityLabel(modality)),
                  if (model.verified)
                    const _MetaChip(
                      icon: Icons.verified,
                      label: StringsFa.verified,
                      highlighted: true,
                    ),
                  if (model.noCreditCard)
                    const _MetaChip(
                      icon: Icons.credit_card_off,
                      label: StringsFa.noCreditCardShort,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _orderedModalities() {
    final ordered = <String>[];
    for (final modality in StringsFa.modalityOrder) {
      if (model.modalities.contains(modality)) ordered.add(modality);
    }
    final extras = model.modalities
        .where((modality) => !StringsFa.modalityOrder.contains(modality))
        .toList()
      ..sort();
    return [...ordered, ...extras];
  }
}

class _ProbeBadge extends StatelessWidget {
  const _ProbeBadge({required this.probe});

  final ProbeRow probe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stale = isProbeStale(probe.probedAt);
    final foreground = probe.ok
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onErrorContainer;
    final background = probe.ok
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.errorContainer;

    return Tooltip(
      message: '${StringsFa.lastTested}: ${formatDateTime(probe.probedAt)}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              probe.ok ? Icons.check_circle : Icons.cancel,
              size: 14,
              color: foreground,
            ),
            const SizedBox(width: 4),
            if (stale) ...[
              Icon(Icons.schedule, size: 12, color: foreground),
              const SizedBox(width: 4),
              Text(
                StringsFa.needsRetest,
                style: theme.textTheme.labelSmall?.copyWith(color: foreground),
              ),
            ] else
              Text(
                formatProbeDate(probe.probedAt),
                style: theme.textTheme.labelSmall?.copyWith(color: foreground),
              ),
          ],
        ),
      ),
    );
  }
}

/// The score of a model, with the band it falls in.
///
/// The number is written in Persian digits, like every other number on this
/// screen, and the band name is the tooltip: the colour is read first, and the
/// word says what the colour means for someone who cannot see it.
class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final band = scoreBandOf(score);
    return Tooltip(
      message: '${StringsFa.score}: ${scoreBandLabel(band)}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          formatScore(score),
          style: theme.textTheme.labelLarge?.copyWith(
            color: scoreBandColor(context, band),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    this.icon,
    this.highlighted = false,
  });

  final String label;
  final IconData? icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = highlighted
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurfaceVariant;
    final background = highlighted
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.surfaceContainerHighest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
