/// Small formatting helpers shared by the catalog UI.
library;

/// Formats a context window size using compact notation, e.g. `1.0M`, `128K`.
String formatContextTokens(int? tokens) {
  if (tokens == null || tokens <= 0) return '—';
  if (tokens >= 1000000) {
    return '${(tokens / 1000000).toStringAsFixed(1)}M';
  }
  if (tokens >= 1000) {
    return '${(tokens / 1000).toStringAsFixed(0)}K';
  }
  return '$tokens';
}

/// Formats a calendar date as `yyyy/MM/dd` without timezone conversion.
///
/// Release dates are published as UTC calendar dates, so converting them to
/// local time could shift them to the previous day.
String formatDate(DateTime? value) {
  if (value == null) return '—';
  final date = '${value.year.toString().padLeft(4, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.day.toString().padLeft(2, '0')}';
  return date;
}

/// Formats a timestamp as `yyyy/MM/dd HH:mm` in the device's local time.
String formatDateTime(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final date = '${local.year.toString().padLeft(4, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/'
      '${local.day.toString().padLeft(2, '0')}';
  final time = '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
  return '$date $time';
}
