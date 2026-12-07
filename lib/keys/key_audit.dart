import 'dart:convert';

/// When a stored key was last used, and nothing else.
///
/// The audit log answers "is this key still in use?" without keeping a copy of
/// the key: the slug and the moment are the whole record, so a stolen database
/// leaks the fact that a key was used — not the key.
class KeyAuditLog {
  const KeyAuditLog([this._entries = const <String, DateTime>{}]);

  final Map<String, DateTime> _entries;

  /// Whether anything was ever recorded.
  bool get isEmpty => _entries.isEmpty;

  /// The slugs with a recorded use, newest first.
  List<String> get slugs {
    final sorted = _entries.keys.toList()
      ..sort((a, b) => _entries[b]!.compareTo(_entries[a]!));
    return sorted;
  }

  /// When [slug] was last used, or `null` when it never was.
  DateTime? lastUsed(String slug) => _entries[slug];

  /// The most recent use in the log, or `null` when it is empty.
  DateTime? get latestUse =>
      _entries.values.fold<DateTime?>(null, (latest, at) {
        if (latest == null || at.isAfter(latest)) return at;
        return latest;
      });

  /// Records a use of [slug] at [at].
  ///
  /// An older moment never overwrites a newer one: a use recorded late (a
  /// background job finishing after the next one started) must not make the
  /// log say the key was used in the past.
  KeyAuditLog record(String slug, DateTime at) {
    final current = _entries[slug];
    final recorded = current != null && current.isAfter(at) ? current : at;
    return KeyAuditLog(<String, DateTime>{..._entries, slug: recorded});
  }

  /// Removes the record of [slug], for when its key is deleted.
  KeyAuditLog forget(String slug) {
    if (!_entries.containsKey(slug)) return this;
    return KeyAuditLog(Map<String, DateTime>.from(_entries)..remove(slug));
  }

  /// Forgets every record, as part of "delete all data".
  KeyAuditLog clear() => const KeyAuditLog();
}

/// The stored shape of a key audit log: one row of `{slug: iso8601}`.
///
/// The row deliberately holds no key material, only the moments.
String encodeKeyAudit(KeyAuditLog log) {
  return jsonEncode(<String, String>{
    for (final entry in log.entries.entries)
      entry.key: entry.value.toIso8601String(),
  });
}

/// Reads back what [encodeKeyAudit] wrote, or `null` when the row is unusable.
KeyAuditLog? decodeKeyAudit(String raw) {
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map) return null;
  final entries = <String, DateTime>{};
  for (final entry in decoded.entries) {
    final at = entry.value is String ? DateTime.tryParse(entry.value) : null;
    if (at == null) continue;
    entries[entry.key] = at;
  }
  return KeyAuditLog(entries);
}

/// Internal read of the log's entries.
extension _KeyAuditEntries on KeyAuditLog {
  Map<String, DateTime> get entries => _entries;
}
