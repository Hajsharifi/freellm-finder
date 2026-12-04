/// Replaces every occurrence of [apiKey] in [value] with a placeholder.
///
/// This is defense in depth: even if an adapter accidentally embeds the key in
/// a message, it is replaced before the result is returned or stored.
String redactSecret(String value, String? apiKey) {
  if (apiKey == null || apiKey.isEmpty) return value;
  var redacted = value.replaceAll(apiKey, '***');
  final encoded = Uri.encodeComponent(apiKey);
  if (encoded != apiKey) {
    redacted = redacted.replaceAll(encoded, '***');
  }
  return redacted;
}

/// [redactSecret] for nullable values.
String? redactSecretNullable(String? value, String? apiKey) {
  if (value == null) return null;
  return redactSecret(value, apiKey);
}
