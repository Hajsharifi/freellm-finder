import 'package:freellm_finder/data/models/provider_info.dart';

/// Merges catalog providers, custom providers and base-URL overrides.
///
/// Catalog providers come first, custom providers last. An override replaces
/// the base URL of the provider with the same slug; overrides for unknown
/// slugs are ignored.
List<ProviderInfo> mergeProviders({
  required List<ProviderInfo> catalog,
  required List<ProviderInfo> custom,
  Map<String, String> overrides = const <String, String>{},
}) {
  final merged = <ProviderInfo>[...catalog, ...custom];
  if (overrides.isEmpty) return merged;

  return merged.map((provider) {
    final override = overrides[provider.slug];
    if (override == null || override.trim().isEmpty) return provider;
    return provider.copyWith(baseUrl: override.trim());
  }).toList();
}
