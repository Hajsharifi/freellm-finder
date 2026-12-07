const String _latinDigits = '0123456789';
const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Replaces every Latin digit in [value] with its Persian counterpart.
///
/// The app is Persian first: a number spelled in Latin digits in a Persian
/// sentence reads as a bug, so the conversion is shared by every formatter
/// instead of being re-implemented per screen.
String faDigits(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    final index = _latinDigits.indexOf(char);
    buffer.write(index == -1 ? char : _persianDigits[index]);
  }
  return buffer.toString();
}
