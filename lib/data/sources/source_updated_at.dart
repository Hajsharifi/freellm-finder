/// Parses a catalog source's own "last updated" stamp.
///
/// Sources publish either a full ISO-8601 timestamp or a bare calendar date
/// (`2026-12-24`). A bare date means that day in UTC; parsing it as local
/// midnight would shift the catalog's freshness date by the device timezone.
DateTime? parseSourceUpdatedAt(Object? raw) {
  if (raw is! String || raw.trim().isEmpty) return null;
  final value = raw.trim();
  final dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (dateOnly != null) {
    return DateTime.utc(
      int.parse(dateOnly.group(1)!),
      int.parse(dateOnly.group(2)!),
      int.parse(dateOnly.group(3)!),
    );
  }
  return DateTime.tryParse(value)?.toUtc();
}
