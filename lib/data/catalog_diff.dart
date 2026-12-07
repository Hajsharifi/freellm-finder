import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';

/// What the app remembers about one catalog entry between two refreshes.
class CatalogMemoryEntry {
  const CatalogMemoryEntry({
    required this.rowId,
    required this.displayName,
    required this.providerName,
    required this.fingerprint,
  });

  /// The identity of the entry ([FreeModel.rowId]).
  final String rowId;

  /// The model name as shown in the list.
  final String displayName;

  /// The provider name as shown in the list.
  final String providerName;

  /// The [catalogFingerprint] of the entry.
  final String fingerprint;
}

/// One line of a catalog change.
class CatalogDiffEntry {
  const CatalogDiffEntry({
    required this.rowId,
    required this.displayName,
    required this.providerName,
  });

  final String rowId;
  final String displayName;
  final String providerName;
}

/// A change inside an entry that stayed in the catalog.
class CatalogDiffChange {
  const CatalogDiffChange({
    required this.rowId,
    required this.displayName,
    required this.providerName,
    required this.before,
    required this.after,
  });

  final String rowId;
  final String displayName;
  final String providerName;

  /// The [catalogFingerprint] of the entry as it was.
  final String before;

  /// The [catalogFingerprint] of the entry as it is now.
  final String after;
}

/// What changed between two catalog snapshots.
class CatalogDiff {
  const CatalogDiff({
    this.added = const <CatalogDiffEntry>[],
    this.removed = const <CatalogDiffEntry>[],
    this.changed = const <CatalogDiffChange>[],
    this.hasPrevious = false,
  });

  /// The entries that were not in the previous snapshot.
  final List<CatalogDiffEntry> added;

  /// The entries that left the catalog.
  final List<CatalogDiffEntry> removed;

  /// The entries whose offer changed.
  final List<CatalogDiffChange> changed;

  /// Whether there was a previous snapshot to compare with.
  ///
  /// A first run after an install has none, and an empty report then means
  /// "nothing to compare", not "nothing changed".
  final bool hasPrevious;

  /// Whether nothing moved at all.
  bool get isEmpty => added.isEmpty && removed.isEmpty && changed.isEmpty;

  /// How many lines the report has in total.
  int get length => added.length + removed.length + changed.length;
}

/// The fields of a catalog entry that matter to the user.
///
/// The fingerprint is what a refresh compares: two entries with the same
/// fingerprint are the same offer, whatever the page said about them again.
String catalogFingerprint(FreeModel model) {
  final modalities = model.modalities.toList()..sort();
  return <String>[
    'score=${model.score}',
    'context=${model.contextTokens}',
    'modalities=${modalities.join(",")}',
    'noCreditCard=${model.noCreditCard}',
    'verified=${model.verified}',
    'free=${model.free}',
  ].join('|');
}

/// Compares two catalog snapshots, entry by entry.
///
/// The comparison is by `rowId`, the identity the app uses everywhere: two
/// providers offering the same model id are two entries, which is what the user
/// sees in the list.
CatalogDiff diffCatalogs({
  required List<FreeModel> before,
  required List<FreeModel> after,
}) {
  return diffAgainstMemory(
    memory: {
      for (final model in before)
        model.rowId: CatalogMemoryEntry(
          rowId: model.rowId,
          displayName: model.displayName,
          providerName: model.providerName,
          fingerprint: catalogFingerprint(model),
        ),
    },
    after: after,
  );
}

/// Compares a catalog against the memory of the previous one.
CatalogDiff diffAgainstMemory({
  required Map<String, CatalogMemoryEntry> memory,
  required List<FreeModel> after,
}) {
  final added = <CatalogDiffEntry>[];
  final removed = <CatalogDiffEntry>[];
  final changed = <CatalogDiffChange>[];
  final seen = <String>{};

  for (final model in after) {
    seen.add(model.rowId);
    final previous = memory[model.rowId];
    if (previous == null) {
      added.add(
        CatalogDiffEntry(
          rowId: model.rowId,
          displayName: model.displayName,
          providerName: model.providerName,
        ),
      );
      continue;
    }
    final fingerprint = catalogFingerprint(model);
    if (fingerprint == previous.fingerprint) continue;
    changed.add(
      CatalogDiffChange(
        rowId: model.rowId,
        displayName: model.displayName,
        providerName: model.providerName,
        before: previous.fingerprint,
        after: fingerprint,
      ),
    );
  }

  for (final entry in memory.values) {
    if (seen.contains(entry.rowId)) continue;
    removed.add(
      CatalogDiffEntry(
        rowId: entry.rowId,
        displayName: entry.displayName,
        providerName: entry.providerName,
      ),
    );
  }

  added.sort((left, right) => _byEntryKey(left).compareTo(_byEntryKey(right)));
  removed
      .sort((left, right) => _byEntryKey(left).compareTo(_byEntryKey(right)));
  changed
      .sort((left, right) => _byChangeKey(left).compareTo(_byChangeKey(right)));

  return CatalogDiff(
    added: added,
    removed: removed,
    changed: changed,
    hasPrevious: true,
  );
}

/// The compact form of a snapshot that a refresh stores in one database row.
///
/// Only what the diff needs is kept — the identity, the name and the
/// fingerprint — so a catalog of hundreds of entries costs one small row
/// instead of a second copy of the catalogue.
String encodeCatalogMemory(List<FreeModel> models) {
  final byId = <String, List<dynamic>>{
    for (final model in models)
      model.rowId: <dynamic>[
        model.displayName,
        model.providerName,
        catalogFingerprint(model),
      ],
  };
  return jsonEncode(byId);
}

/// Reads back what [encodeCatalogMemory] wrote.
///
/// A row that does not match the shape is answered with an empty memory, so a
/// damaged row costs the user a "nothing to compare" report instead of a crash
/// on the home screen.
Map<String, CatalogMemoryEntry> decodeCatalogMemory(String raw) {
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return <String, CatalogMemoryEntry>{};
  }
  if (decoded is! Map) return <String, CatalogMemoryEntry>{};
  final memory = <String, CatalogMemoryEntry>{};
  for (final entry in decoded.entries) {
    final value = entry.value;
    if (value is! List || value.length < 3) continue;
    memory[entry.key] = CatalogMemoryEntry(
      rowId: entry.key,
      displayName: '${value[0]}',
      providerName: '${value[1]}',
      fingerprint: '${value[2]}',
    );
  }
  return memory;
}

String _byEntryKey(CatalogDiffEntry entry) =>
    '${entry.providerName}/${entry.displayName}';

/// The order of a changed entry, so the report reads in one direction.
String _byChangeKey(CatalogDiffChange change) =>
    '${change.providerName}/${change.displayName}';
