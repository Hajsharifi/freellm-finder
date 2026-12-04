import 'package:freellm_finder/data/models/provider_info.dart';

/// How a request is authenticated.
///
/// The API key is never rendered in a message; [headers] is the only place it
/// is exposed to the HTTP layer.
class ProbeAuth {
  const ProbeAuth({required this.apiKey, this.headerName, this.headerValue});

  /// No authentication header is sent (local endpoints without a key).
  const ProbeAuth.none()
      : apiKey = '',
        headerName = null,
        headerValue = null;

  /// `Authorization: Bearer <apiKey>`.
  factory ProbeAuth.bearer(String apiKey) => ProbeAuth(
        apiKey: apiKey,
        headerName: 'Authorization',
        headerValue: 'Bearer $apiKey',
      );

  /// A custom header, e.g. `x-api-key: <apiKey>`.
  factory ProbeAuth.header(String name, String apiKey) => ProbeAuth(
        apiKey: apiKey,
        headerName: name,
        headerValue: apiKey,
      );

  /// Builds the auth for [provider] from its stored [apiKey].
  ///
  /// Providers that need no key, and providers without a stored key, get
  /// anonymous auth. A provider with an [ProviderInfo.authHeader] uses that
  /// header; everything else uses `Authorization: Bearer`.
  factory ProbeAuth.forProvider(ProviderInfo provider, String? apiKey) {
    if (!provider.requiresKey || apiKey == null || apiKey.trim().isEmpty) {
      return const ProbeAuth.none();
    }
    final header = provider.authHeader?.trim();
    if (header == null || header.isEmpty) {
      return ProbeAuth.bearer(apiKey.trim());
    }
    return ProbeAuth.header(header, apiKey.trim());
  }

  /// The raw key. The Gemini endpoint carries it in the query string.
  final String apiKey;

  /// The auth header name, or null when no auth is sent.
  final String? headerName;

  /// The auth header value, or null when no auth is sent.
  final String? headerValue;

  /// Whether no authentication is sent at all.
  bool get isAnonymous => headerName == null;

  /// The headers to send with the request.
  Map<String, String> get headers => headerName == null
      ? const <String, String>{}
      : <String, String>{headerName!: headerValue!};
}
