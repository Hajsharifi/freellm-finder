import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_audit.dart';

/// Reads and writes the key audit log in one database row.
///
/// The row holds no key material — only the slug and the moment of the last
/// use — so it is safe to back up and safe to leave on a device the user is
/// about to hand over.
class KeyAuditRepository {
  const KeyAuditRepository(this._db);

  final AppDatabase _db;

  /// The stored log.
  Future<KeyAuditLog> read() async {
    final row = await (_db.select(_db.meta)
          ..where((table) => table.key.equals(_metaKey)))
        .getSingleOrNull();
    if (row == null) return const KeyAuditLog();
    return decodeKeyAudit(row.value) ?? const KeyAuditLog();
  }

  /// Records a use of [slug] at [at].
  ///
  /// An older moment never overwrites a newer one, so a use recorded late does
  /// not make the log lie about when the key was last used.
  Future<void> record(String slug, DateTime at) async {
    final current = await read();
    await _write(current.record(slug, at));
  }

  /// Removes the record of [slug], for when its key is deleted.
  Future<void> forget(String slug) async {
    final current = await read();
    if (current.lastUsed(slug) == null) return;
    await _write(current.forget(slug));
  }

  /// Forgets every record, as part of "delete all data".
  Future<void> clear() => _write(const KeyAuditLog());

  Future<void> _write(KeyAuditLog log) async {
    await _db.into(_db.meta).insertOnConflictUpdate(
          MetaCompanion.insert(
            key: _metaKey,
            value: encodeKeyAudit(log),
          ),
        );
  }

  static const String _metaKey = 'key_audit';
}

/// The audit row of a key, with the dates the UI shows.
class KeyAuditEntry {
  const KeyAuditEntry({required this.slug, required this.lastUsedAt});

  final String slug;
  final DateTime lastUsedAt;
}

/// Reads the audit log as the entries the settings screen lists.
extension KeyAuditEntries on KeyAuditLog {
  /// The entries, newest first.
  List<KeyAuditEntry> get asEntries => <KeyAuditEntry>[
        for (final slug in slugs)
          KeyAuditEntry(slug: slug, lastUsedAt: lastUsed(slug)!),
      ];
}
