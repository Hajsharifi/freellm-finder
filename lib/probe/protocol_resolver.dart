/// The wire protocol used to talk to a provider.
enum ProviderProtocol { openAi, gemini, cohere }

/// Resolves the protocol for a provider.
///
/// An explicit [apiFormat] always wins. Otherwise the provider slug and the
/// catalog's verified protocols decide, exactly as before custom providers
/// existed.
ProviderProtocol resolveProtocol({
  String? apiFormat,
  required String providerSlug,
  List<String> verifiedProtocols = const <String>[],
}) {
  final format = apiFormat?.toLowerCase() ?? '';
  if (format.contains('gemini') || format.contains('generatecontent')) {
    return ProviderProtocol.gemini;
  }
  if (format.contains('cohere')) return ProviderProtocol.cohere;
  if (format.contains('openai')) return ProviderProtocol.openAi;

  final slug = providerSlug.toLowerCase();
  final protocols = verifiedProtocols.join(' ').toLowerCase();
  if (slug == 'google-gemini' ||
      protocols.contains('gemini') ||
      protocols.contains('generatecontent')) {
    return ProviderProtocol.gemini;
  }
  if (slug == 'cohere' || protocols.contains('cohere')) {
    return ProviderProtocol.cohere;
  }
  return ProviderProtocol.openAi;
}
