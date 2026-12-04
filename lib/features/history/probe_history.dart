import 'package:drift/drift.dart'
    show OrderingMode, OrderingTerm, leftOuterJoin;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/custom_provider_models.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/providers.dart';

/// A probe row joined with the catalog model it belongs to.
///
/// The model may be missing when the catalog was refreshed after the probe was
/// recorded; in that case the raw [ProbeRow.rowId] is used as a fallback name.
/// A probe of a custom provider has no catalog model either, so its model and
/// provider names are taken from the custom provider instead.
class ProbeHistoryEntry {
  const ProbeHistoryEntry({
    required this.probe,
    this.model,
    this.customProviderName,
    this.customModelId,
  });

  final ProbeRow probe;
  final ModelRow? model;

  /// The name of the custom provider the probe belongs to, if any.
  final String? customProviderName;

  /// The model ID of a custom-provider probe, if any.
  final String? customModelId;

  String get modelName => model?.displayName ?? customModelId ?? probe.rowId;

  String get providerName => model?.providerName ?? customProviderName ?? '';
}

/// Probe history, newest first, joined with model display names.
final probeHistoryProvider = StreamProvider<List<ProbeHistoryEntry>>((ref) {
  final db = ref.watch(databaseProvider);
  final customProviders =
      ref.watch(customProvidersProvider).valueOrNull ?? const <ProviderInfo>[];
  final customNames = <String, String>{
    for (final provider in customProviders) provider.slug: provider.name,
  };
  final query = (db.select(db.probes)
        ..orderBy([
          (t) => OrderingTerm(
                expression: t.probedAt,
                mode: OrderingMode.desc,
              ),
        ]))
      .join([
    leftOuterJoin(db.models, db.models.rowId.equalsExp(db.probes.rowId)),
  ]);

  return query.watch().map(
        (rows) => rows.map(
          (row) {
            final probe = row.readTable(db.probes);
            final custom = parseCustomProbeRowId(probe.rowId);
            return ProbeHistoryEntry(
              probe: probe,
              model: row.readTableOrNull(db.models),
              customProviderName:
                  custom == null ? null : customNames[custom.slug],
              customModelId: custom?.modelId,
            );
          },
        ).toList(),
      );
});
