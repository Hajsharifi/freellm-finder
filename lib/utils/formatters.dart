/// Small formatting helpers shared by the catalog UI.
library;

import 'package:shamsi_date/shamsi_date.dart';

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

/// Formats a calendar date as a Jalali (Shamsi) `yyyy/MM/dd` string.
///
/// Release dates are published as UTC calendar dates, so the date components
/// are used as-is (no timezone conversion) to avoid shifting the day.
String formatDate(DateTime? value) {
  if (value == null) return '—';
  final jalali = Jalali.fromDateTime(value);
  return '${jalali.year}/'
      '${jalali.month.toString().padLeft(2, '0')}/'
      '${jalali.day.toString().padLeft(2, '0')}';
}

/// Formats a timestamp as a Jalali `yyyy/MM/dd HH:mm` in local time.
String formatDateTime(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final jalali = Jalali.fromDateTime(local);
  final date = '${jalali.year}/'
      '${jalali.month.toString().padLeft(2, '0')}/'
      '${jalali.day.toString().padLeft(2, '0')}';
  final time = '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
  return '$date $time';
}

/// Probes older than this are considered stale and should be re-run.
const Duration probeStaleAfter = Duration(days: 7);

/// Whether [probedAt] is older than [probeStaleAfter].
bool isProbeStale(DateTime probedAt, {DateTime? now}) =>
    (now ?? DateTime.now()).difference(probedAt) > probeStaleAfter;

/// Formats a probe timestamp as a short local calendar date, e.g. `2026/12/02`.
String formatProbeDate(DateTime value) => formatDate(value.toLocal());

/// Formats a probe latency for display, e.g. `۲ ثانیه` or `۴۵۰ میلی‌ثانیه`.
String formatLatency(Duration latency) {
  final milliseconds = latency.inMilliseconds;
  if (milliseconds < 1000) {
    return '${_toPersianDigits('$milliseconds')} میلی‌ثانیه';
  }
  final seconds = milliseconds / 1000;
  final text = seconds == seconds.roundToDouble()
      ? seconds.toStringAsFixed(0)
      : seconds.toStringAsFixed(1);
  return '${_toPersianDigits(text)} ثانیه';
}

const _latinDigits = '0123456789';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

String _toPersianDigits(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    final index = _latinDigits.indexOf(char);
    buffer.write(index == -1 ? char : _persianDigits[index]);
  }
  return buffer.toString();
}
