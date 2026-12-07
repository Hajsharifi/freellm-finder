import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/home/score_bands.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// The row IDs the user picked for the comparison.
class CompareSelection {
  const CompareSelection(this.rowIds);

  const CompareSelection.empty() : rowIds = const <String>[];

  /// The picked row IDs, in the order they were picked.
  final List<String> rowIds;

  /// How many models a comparison can hold.
  static const int max = 3;

  bool get isEmpty => rowIds.isEmpty;

  /// Whether another model may be added.
  bool get canAdd => rowIds.length < max;

  /// Adds [rowId], or returns the same selection when the cap is reached or
  /// the model is already picked.
  CompareSelection toggle(String rowId) {
    if (rowIds.contains(rowId)) {
      return CompareSelection(rowIds.where((id) => id != rowId).toList());
    }
    if (!canAdd) return this;
    return CompareSelection(<String>[...rowIds, rowId]);
  }

  CompareSelection clear() => const CompareSelection.empty();
}

/// The chosen models of the comparison.
final compareSelectionProvider =
    StateNotifierProvider<CompareSelectionNotifier, CompareSelection>((ref) {
  return CompareSelectionNotifier();
});

/// Adds a model to the comparison, or removes it when it is already picked.
class CompareSelectionNotifier extends StateNotifier<CompareSelection> {
  CompareSelectionNotifier() : super(const CompareSelection.empty());

  void toggle(String rowId) => state = state.toggle(rowId);

  void clear() => state = state.clear();
}

/// One line of a side-by-side comparison.
class CompareRow {
  const CompareRow({
    required this.label,
    required this.values,
  });

  /// The Persian label of the line, e.g. "context".
  final String label;

  /// One value per compared model, in the order the models are shown.
  final List<String> values;
}

/// Builds the lines of a side-by-side comparison of [models].
///
/// Every line is one row of the same table for every model: reading down a
/// column is reading one model, reading across is comparing one thing.
List<CompareRow> compareRows(List<FreeModel> models) {
  if (models.isEmpty) return const <CompareRow>[];
  return <CompareRow>[
    CompareRow(
      label: StringsFa.providers,
      values: [for (final model in models) model.providerName],
    ),
    CompareRow(
      label: StringsFa.compareContext,
      values: [
        for (final model in models) formatContextTokens(model.contextTokens),
      ],
    ),
    CompareRow(
      label: StringsFa.compareScore,
      values: [
        for (final model in models) formatScore(model.score),
      ],
    ),
    CompareRow(
      label: StringsFa.compareModalities,
      values: [
        for (final model in models) model.modalities.join(', '),
      ],
    ),
    CompareRow(
      label: StringsFa.compareCard,
      values: [
        for (final model in models)
          model.noCreditCard ? StringsFa.withoutCard : StringsFa.withCard,
      ],
    ),
    CompareRow(
      label: StringsFa.compareVerified,
      values: [
        for (final model in models)
          model.verified ? StringsFa.verifiedYes : StringsFa.unverified,
      ],
    ),
    CompareRow(
      label: StringsFa.compareRate,
      values: [
        for (final model in models) model.rateLimitText ?? '—',
      ],
    ),
    CompareRow(
      label: StringsFa.compareReleased,
      values: [
        for (final model in models) formatDate(model.releasedAt),
      ],
    ),
  ];
}

/// Reads a model of the comparison by its row ID.
FreeModel? modelInSnapshot(CatalogSnapshot? snapshot, String rowId) {
  if (snapshot == null) return null;
  for (final model in snapshot.models) {
    if (model.rowId == rowId) return model;
  }
  return null;
}

/// The screen that puts two or three models side by side.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(compareSelectionProvider);
    final snapshot = ref.watch(catalogProvider).valueOrNull;
    final models = <FreeModel>[
      for (final rowId in selection.rowIds)
        if (modelInSnapshot(snapshot, rowId) case final model?) model,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFa.compareTitle),
        actions: [
          if (!selection.isEmpty)
            IconButton(
              tooltip: StringsFa.clearFilters,
              onPressed: ref.read(compareSelectionProvider.notifier).clear,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: models.length < 2
          ? _CompareEmpty(count: models.length)
          : _CompareTable(models: models),
    );
  }
}

class _CompareEmpty extends StatelessWidget {
  const _CompareEmpty({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.compare_arrows, size: 56),
            const SizedBox(height: 16),
            Text(
              count == 0 ? StringsFa.compareEmpty : StringsFa.compareNeedsTwo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              StringsFa.compareHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareTable extends StatelessWidget {
  const _CompareTable({required this.models});

  final List<FreeModel> models;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = compareRows(models);

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(
              theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4)),
          columns: [
            const DataColumn(label: Text('')),
            for (final model in models)
              DataColumn(
                label: SizedBox(
                  width: 140,
                  child: Text(
                    model.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
          rows: [
            for (final row in rows)
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      row.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final value in row.values)
                    DataCell(
                      SizedBox(
                        width: 140,
                        child: Text(
                          value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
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
