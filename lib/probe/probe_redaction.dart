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
    redacted = redacted.replaceAll(variant, '***');
  }
  return redacted;
}

/// [redactSecret] for nullable values.
String? redactSecretNullable(String? value, String? apiKey) {
  if (value == null) return null;
  return redactSecret(value, apiKey);
}

/// The content of [apiKey] as it appears inside a JSON string.
String _jsonEscaped(String apiKey) {
  final encoded = jsonEncode(apiKey);
  return encoded.substring(1, encoded.length - 1);
}
