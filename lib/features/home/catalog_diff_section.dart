import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/catalog_diff.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// The key of the card that reports what the catalogue changed.
const ValueKey<String> catalogDiffCardKey = ValueKey<String>('catalog-diff');

/// The card that answers "what did the catalogue change since I last looked".
///
/// The report is built from the snapshot stored before the last refresh, so it
/// works after a restart and cannot be spoofed by a source order change.
class CatalogDiffSection extends ConsumerWidget {
  const CatalogDiffSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diffAsync = ref.watch(catalogDiffProvider);
    final diff = diffAsync.valueOrNull;
    final theme = Theme.of(context);

    // While the report is being read the card says so, instead of claiming
    // there is nothing to compare: "no previous snapshot" is a report, and a
    // report is not made before its numbers exist.
    //
    // The waiting state is a line, not a spinner: a spinner on the home screen
    // would animate a number that arrives in milliseconds, and an animation
    // that never stops would look broken.
    if (diff == null && diffAsync.isLoading) {
      return Card(
        key: catalogDiffCardKey,
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: Icon(
            Icons.difference_outlined,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          title: Text(
            StringsFa.catalogChanges,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: const Text(StringsFa.catalogDiffPending),
        ),
      );
    }

    final headline = _headline(diff, diffAsync.hasError);
    final lines = _lines(diff);

    return Card(
      key: catalogDiffCardKey,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.difference_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    StringsFa.catalogChanges,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (diff != null && !diff.isEmpty)
                  Text(
                    '${diff.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              headline,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _headline(CatalogDiff? diff, bool hasError) {
    if (diff == null || hasError) return StringsFa.catalogDiffUnavailable;
    if (!diff.hasPrevious) return StringsFa.catalogNoPrevious;
    if (diff.isEmpty) return StringsFa.catalogNoChanges;
    final parts = <String>[];
    if (diff.added.isNotEmpty) {
      parts.add('${diff.added.length} ${StringsFa.catalogAdded}');
    }
    if (diff.removed.isNotEmpty) {
      parts.add('${diff.removed.length} ${StringsFa.catalogRemoved}');
    }
    if (diff.changed.isNotEmpty) {
      parts.add('${diff.changed.length} ${StringsFa.catalogChanged}');
    }
    return parts.join('، ');
  }

  List<String> _lines(CatalogDiff? diff) {
    if (diff == null || diff.isEmpty) return const <String>[];
    final lines = <String>[];
    for (final entry in diff.added.take(3)) {
      lines.add('${entry.providerName} / ${entry.displayName}');
    }
    for (final change in diff.changed.take(3)) {
      lines.add('${change.providerName} / ${change.displayName}');
    }
    return lines;
  }
}
