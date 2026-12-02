import 'package:drift/drift.dart'
    show OrderingMode, OrderingTerm, leftOuterJoin;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/providers.dart';

/// A probe row joined with the catalog model it belongs to.
///
/// The model may be missing when the catalog was refreshed after the probe was
/// recorded; in that case the raw [ProbeRow.rowId] is used as a fallback name.
class ProbeHistoryEntry {
  const ProbeHistoryEntry({required this.probe, this.model});

  final ProbeRow probe;
  final ModelRow? model;

  String get modelName => model?.displayName ?? probe.rowId;

  String get providerName => model?.providerName ?? '';
}

/// Probe history, newest first, joined with model display names.
final probeHistoryProvider = StreamProvider<List<ProbeHistoryEntry>>((ref) {
  final db = ref.watch(databaseProvider);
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
        (rows) => rows
            .map(
              (row) => ProbeHistoryEntry(
                probe: row.readTable(db.probes),
                model: row.readTableOrNull(db.models),
              ),
            )
            .toList(),
      );
});
