import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';

/// Scrubs credentials out of the probe history.
///
/// The app redacts a probe result before it stores it, but the versions
/// before v0.6.2 kept the raw response body of a failed probe. A provider can
/// put the submitted key into its answer, so those rows can hold a credential
/// that is shown in the history and written into a backup.
///
/// The sanitizer rewrites the free-form text of the old rows with the same
/// rules the backup uses: the stored keys are removed by their exact value,
/// and a token that has the shape of a credential is removed even when its
/// key is not known anymore.
class HistorySanitizer {
  HistorySanitizer({
    required AppDatabase db,
    required KeyStore keys,
    int minLength = defaultRedactionMinLength,
  })  : _db = db,
        _keys = keys,
        _minLength = minLength;

  /// The marker that records that the history has been scrubbed.
  static const String doneFlagKey = 'history_sanitized_v1';

  final AppDatabase _db;
  final KeyStore _keys;
  final int _minLength;

  /// Rewrites every probe row that still holds a credential.
  ///
  /// Returns the number of rows that were changed. A run that finds nothing
  /// to change is remembered, so the next start does not walk the history
  /// again; a key that is stored later clears the marker, because that key
  /// can still be in an old row.
  Future<int> sanitize() async {
    final storedKeys = (await _keys.exportAll())
        .values
        .where((key) => key.trim().isNotEmpty)
        .toSet();
    final marker = await _readMarker(storedKeys);
    if (marker) return 0;

    final rows = await _db.select(_db.probes).get();
    var changed = 0;

    for (final row in rows) {
      final rowId = _clean(row.rowId, storedKeys);
      final message = _clean(row.message, storedKeys);
      final technicalDetail = _cleanNullable(row.technicalDetail, storedKeys);
      final stage = _cleanNullable(row.stage, storedKeys);

      if (rowId == row.rowId &&
          message == row.message &&
          technicalDetail == row.technicalDetail &&
          stage == row.stage) {
        continue;
      }

      await (_db.update(_db.probes)..where((table) => table.id.equals(row.id)))
          .write(
        ProbesCompanion(
          rowId: Value(rowId),
          message: Value(message),
          stage: Value(stage),
          technicalDetail: Value(technicalDetail),
        ),
      );
      changed++;
    }

    await _writeMarker(storedKeys);
    return changed;
  }

  /// [value] without any of the [keys] and without a token that has the shape
  /// of a credential.
  String _clean(String value, Set<String> keys) {
    var cleaned = value;
    // The longest key first: a key can be a prefix of another one.
    final ordered = keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final key in ordered) {
      cleaned = redactSecret(cleaned, key);
    }
    return redactOpaqueCredentials(cleaned, minLength: _minLength);
  }

  String? _cleanNullable(String? value, Set<String> keys) {
    if (value == null) return null;
    return _clean(value, keys);
  }

  /// Whether the history has already been scrubbed for this set of keys.
  ///
  /// The marker names the keys and the threshold it was written for, so a key
  /// that is stored later — or a threshold that is lowered — makes the
  /// sanitizer run again.
  Future<bool> _readMarker(Set<String> keys) async {
    final row = await (_db.select(_db.meta)
          ..where((table) => table.key.equals(doneFlagKey)))
        .getSingleOrNull();
    if (row == null) return false;
    if (row.value == _markerValue(keys)) return true;
    return false;
  }

  Future<void> _writeMarker(Set<String> keys) async {
    await _db.into(_db.meta).insertOnConflictUpdate(
          MetaCompanion.insert(
            key: doneFlagKey,
            value: _markerValue(keys),
          ),
        );
  }

  /// The marker value for [keys].
  ///
  /// The keys themselves are not part of the value: a marker must never hold
  /// a credential. Their count and a fingerprint are enough to tell whether
  /// the set of keys changed, and the threshold is part of the value because
  /// a lower threshold masks tokens that the previous run kept.
  String _markerValue(Set<String> keys) {
    final ordered = keys.toList()..sort();
    var hash = 0;
    for (final key in ordered) {
      for (final unit in key.codeUnits) {
        hash = (hash * 31 + unit) & 0x7fffffff;
      }
      hash = (hash * 31 + 10) & 0x7fffffff;
    }
    return '${ordered.length}:$hash:$_minLength';
  }
}
