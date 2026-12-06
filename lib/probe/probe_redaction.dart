import 'dart:convert';

/// Replaces every occurrence of [apiKey] in [value] with a placeholder.
///
/// This is defense in depth: even if an adapter accidentally embeds the key in
/// a message, it is replaced before the result is returned or stored.
///
/// The key is also replaced in its encoded forms. A response body is JSON
/// encoded before it is shown, which escapes quotes and backslashes, and the
/// Gemini endpoint carries the key in a query string, where a space becomes
/// `+` instead of `%20`.
String redactSecret(String value, String? apiKey) {
  if (apiKey == null || apiKey.isEmpty) return value;

  final variants = <String>{
    apiKey,
    _jsonEscaped(apiKey),
    Uri.encodeComponent(apiKey),
    Uri.encodeQueryComponent(apiKey),
  }..removeWhere((variant) => variant.isEmpty);

  // The longest variant first: the JSON-escaped form of a key can contain the
  // raw key as a prefix, and replacing the raw key first would break it.
  final ordered = variants.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  var redacted = value;
  for (final variant in ordered) {
    redacted = _replaceVariant(redacted, variant);
  }
  return redacted;
}

/// [redactSecret] for nullable values.
String? redactSecretNullable(String? value, String? apiKey) {
  if (value == null) return null;
  return redactSecret(value, apiKey);
}

/// Replaces the tokens of [value] that have the shape of a credential.
///
/// The known keys are removed by [redactSecret], but the backup has to be
/// clean even when the key of a probe is not known anymore — a row written by
/// an older version of the app, or a key the user has deleted in the
/// meantime. A token that is long enough and that mixes letters and digits
/// has the shape of an API key; a model ID, a path or a sentence does not.
///
/// [minLength] is the shortest token that is treated as a credential. The
/// default of 32 keeps a model ID like `claude-3-7-sonnet-20250219` readable;
/// a user whose keys are shorter can lower the threshold in the settings.
String redactOpaqueCredentials(String value,
    {int minLength = defaultRedactionMinLength}) {
  final threshold = minLength < 1 ? 1 : minLength;
  return value.replaceAllMapped(_opaqueToken(threshold), (match) {
    final token = match.group(0)!;
    final looksLikeACredential =
        _hasLetter.hasMatch(token) && _hasDigit.hasMatch(token);
    return looksLikeACredential ? '***' : token;
  });
}

/// The default shortest token that is treated as a credential.
const int defaultRedactionMinLength = 32;

/// The shortest and the longest threshold the user may choose.
const int minRedactionMinLength = 24;
const int maxRedactionMinLength = 64;

/// Removes every credential from [value].
///
/// Two rules are applied: the exact [apiKey] is removed, and a token that has
/// the shape of a credential is removed even when its key is not known. A
/// provider can put a token of its own into the answer — a key of another
/// account, or a token of an earlier session — so a probe result must not
/// keep a token that only looks like a key.
String redactCredentials(
  String value, {
  String? apiKey,
  int minLength = defaultRedactionMinLength,
}) {
  final cleaned = redactSecret(value, apiKey);
  return redactOpaqueCredentials(cleaned, minLength: minLength);
}

/// [redactCredentials] for nullable values.
String? redactCredentialsNullable(
  String? value, {
  String? apiKey,
  int minLength = defaultRedactionMinLength,
}) {
  if (value == null) return null;
  return redactCredentials(value, apiKey: apiKey, minLength: minLength);
}

/// Replaces [variant] in [value].
///
/// A percent-encoded form is matched case-insensitively for its hex digits:
/// `a%2fb` hides the key just as well as `a%2Fb`, so a provider that echoes
/// the lower-case form must not be able to slip the key through.
String _replaceVariant(String value, String variant) {
  final pattern = _percentEscapePattern(variant);
  if (pattern == null) return value.replaceAll(variant, '***');
  return value.replaceAll(pattern, '***');
}

/// A matcher for the percent-encoded form of [variant], or null when the
/// variant holds no percent escape at all.
///
/// The hex digits of a percent escape are case-insensitive, so the matcher
/// accepts both cases while the rest of the variant stays exact.
RegExp? _percentEscapePattern(String variant) {
  if (!variant.contains('%')) return null;

  final pattern = StringBuffer();
  final literal = StringBuffer();
  var index = 0;

  void flushLiteral() {
    if (literal.isNotEmpty) {
      pattern.write(RegExp.escape(literal.toString()));
      literal.clear();
    }
  }

  while (index < variant.length) {
    final char = variant[index];
    if (char == '%' && index + 2 < variant.length) {
      final hex = variant.substring(index + 1, index + 3);
      if (_hexPair.hasMatch(hex)) {
        flushLiteral();
        pattern
          ..write('%')
          ..write(_hexDigitPattern(hex[0]))
          ..write(_hexDigitPattern(hex[1]));
        index += 3;
        continue;
      }
    }
    literal.write(char);
    index++;
  }
  flushLiteral();

  return RegExp(pattern.toString());
}

/// The pattern of a hex digit: a letter matches in both cases.
String _hexDigitPattern(String digit) {
  if (_isHexLetter(digit)) return '[$digit${digit.toLowerCase()}]';
  return digit;
}

bool _isHexLetter(String digit) {
  final lower = digit.toLowerCase();
  if (lower != digit) return true;
  return lower.compareTo('a') >= 0 && lower.compareTo('f') <= 0;
}

/// The content of [apiKey] as it appears inside a JSON string.
String _jsonEscaped(String apiKey) {
  final encoded = jsonEncode(apiKey);
  return encoded.substring(1, encoded.length - 1);
}

final RegExp _hexPair = RegExp(r'^[0-9A-Fa-f]{2}$');

/// A token of letters, digits, dashes and underscores.
///
/// The token has to be at least [minLength] characters long to have the shape
/// of a credential.
RegExp _opaqueToken(int minLength) => RegExp(
      r'(?<![A-Za-z0-9_-])[A-Za-z0-9_-]{' '$minLength' r',}(?![A-Za-z0-9_-])',
    );

final RegExp _hasLetter = RegExp('[A-Za-z]');
final RegExp _hasDigit = RegExp('[0-9]');
