import 'dart:convert';

/// What a backup file holds, read before it is copied.
///
/// The preview is the promise the user reads before they paste a file into
/// somewhere else: how many probes, how many providers, and — the one that
/// matters — that the file holds no key. A backup whose shape is not the one
/// the app writes is refused rather than half-read.
class BackupPreview {
  const BackupPreview({
    this.probes = 0,
    this.customProviders = 0,
    this.exportedAt,
    this.isKeyDump = false,
    this.keys = 0,
    this.readable = true,
  });

  /// A file that is not a backup or a key dump at all.
  const BackupPreview.unreadable()
      : probes = 0,
        customProviders = 0,
        exportedAt = null,
        isKeyDump = false,
        keys = 0,
        readable = false;

  /// The number of probe rows the file carries.
  final int probes;

  /// The number of user-defined providers the file carries.
  final int customProviders;

  /// When the file was written, when the file says so.
  final DateTime? exportedAt;

  /// Whether the file is a key dump rather than a backup.
  final bool isKeyDump;

  /// How many keys a key dump carries.
  final int keys;

  /// Whether the file is one this app can read.
  final bool readable;

  /// Whether the file carries anything worth copying.
  bool get isEmpty => probes == 0 && customProviders == 0 && keys == 0;

  /// Whether this is a backup that carries no key.
  ///
  /// The question the user asks before they paste a file anywhere is "does
  /// this carry my key?" — and the answer for a history backup is a plain
  /// no, said in the sentence the preview shows.
  bool get hasNoKeys => !isKeyDump && keys == 0;

  /// The file described as one sentence, in Persian.
  String get summary {
    if (!readable) return 'فایل خوانده نمی‌شود';
    if (isKeyDump) {
      return 'خروجی کلید: $keys کلید';
    }
    final parts = <String>['$probes تست'];
    if (customProviders > 0) {
      parts.add('$customProviders پرووایدر دستی');
    }
    return '${parts.join('، ')} — بدون کلید';
  }
}

/// Reads [json] as a backup or a key dump.
///
/// A key dump is `{slug: key}`, a backup is the object `BackupService.export`
/// writes. The two are told apart by the `version` field a backup carries.
BackupPreview describeBackup(String json) {
  Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return const BackupPreview.unreadable();
  }
  if (decoded is! Map) return const BackupPreview.unreadable();

  if (decoded['version'] != null) {
    final probes = decoded['probes'];
    final providers = decoded['customProviders'];
    return BackupPreview(
      probes: probes is List ? probes.length : 0,
      customProviders: providers is List ? providers.length : 0,
      exportedAt: _parseDate(decoded['exportedAt']),
    );
  }

  // No version field: it can only be the key dump, and only if every value is
  // a string. A map of objects is a file we do not understand.
  if (decoded.values.every((value) => value is String)) {
    return BackupPreview(isKeyDump: true, keys: decoded.length);
  }
  return const BackupPreview.unreadable();
}

DateTime? _parseDate(Object? raw) {
  if (raw is! String) return null;
  return DateTime.tryParse(raw);
}
