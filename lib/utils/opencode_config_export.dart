import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';

/// One provider block of an exported OpenCode/OpenChamber configuration.
class OpenCodeProviderEntry {
  const OpenCodeProviderEntry({
    required this.slug,
    required this.name,
    required this.baseUrl,
    required this.modelIds,
  });

  final String slug;
  final String name;
  final String baseUrl;

  /// Model ids in fallback order: the first is the one to try first.
  final List<String> modelIds;
}

/// The environment variable an exported config reads [slug]'s key from when
/// real keys are not embedded.
String openCodeKeyEnvVar(String slug) =>
    'FREELLM_${slug.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '_')}_API_KEY';

/// Picks, for every provider the user can actually call, the models worth
/// putting in an OpenCode config.
///
/// A provider qualifies when a key is saved for it (or it needs none).
/// Models are the user's favorites first, then the highest catalogue
/// scores; at most [maxModelsPerProvider] per provider, so the fallback
/// chain stays readable. Providers without a usable base URL or model id
/// are skipped rather than exported half-configured.
List<OpenCodeProviderEntry> selectOpenCodeEntries({
  required List<ProviderInfo> providers,
  required List<FreeModel> models,
  required Map<String, ModelDetail> detailsByDetailPath,
  required Set<String> savedKeySlugs,
  Set<String> favoriteRowIds = const <String>{},
  int maxModelsPerProvider = 3,
}) {
  final entries = <OpenCodeProviderEntry>[];
  for (final provider in providers) {
    if (provider.requiresKey && !savedKeySlugs.contains(provider.slug)) {
      continue;
    }
    final own = models.where((m) => m.providerSlug == provider.slug).toList()
      ..sort((a, b) {
        final favA = favoriteRowIds.contains(a.rowId) ? 0 : 1;
        final favB = favoriteRowIds.contains(b.rowId) ? 0 : 1;
        if (favA != favB) return favA - favB;
        return (b.score ?? -1).compareTo(a.score ?? -1);
      });
    final modelIds = <String>[];
    String? baseUrl = provider.baseUrl;
    for (final model in own) {
      if (modelIds.length >= maxModelsPerProvider) break;
      final detail = detailsByDetailPath[model.detailPath];
      if (detail == null || detail.modelId.isEmpty) continue;
      if (!modelIds.contains(detail.modelId)) modelIds.add(detail.modelId);
      baseUrl ??= _openAiBaseUrl(detail);
    }
    if (modelIds.isEmpty) {
      // A custom provider may carry hand-entered model ids and no
      // catalogue rows at all.
      modelIds.addAll(provider.modelIds.take(maxModelsPerProvider));
    }
    if (baseUrl == null || baseUrl.isEmpty || modelIds.isEmpty) continue;
    entries.add(
      OpenCodeProviderEntry(
        slug: provider.slug,
        name: provider.name,
        baseUrl: _stripTrailingSlash(baseUrl),
        modelIds: modelIds,
      ),
    );
  }
  return entries;
}

/// Builds a ready-to-save `opencode.json` from [entries].
///
/// Entry order is the fallback order: the first provider's first model
/// becomes OpenCode's `model`, the next distinct model its `small_model`.
/// By default no real key is embedded — each provider reads
/// `{env:FREELLM_<SLUG>_API_KEY}` — because a config file gets copied
/// around. [keysBySlug] is only consulted when [includeKeys] is true,
/// which the UI offers behind an explicit warning.
String buildOpenCodeConfig(
  List<OpenCodeProviderEntry> entries, {
  bool includeKeys = false,
  Map<String, String> keysBySlug = const <String, String>{},
}) {
  final providers = <String, dynamic>{};
  final chain = <String>[];
  for (final entry in entries) {
    final realKey = keysBySlug[entry.slug];
    providers[entry.slug] = <String, dynamic>{
      'npm': '@ai-sdk/openai-compatible',
      'name': entry.name,
      'options': <String, dynamic>{
        'baseURL': entry.baseUrl,
        'apiKey': includeKeys && realKey != null && realKey.isNotEmpty
            ? realKey
            : '{env:${openCodeKeyEnvVar(entry.slug)}}',
      },
      'models': <String, dynamic>{
        for (final id in entry.modelIds) id: <String, dynamic>{'name': id},
      },
    };
    for (final id in entry.modelIds) {
      chain.add('${entry.slug}/$id');
    }
  }
  final config = <String, dynamic>{
    r'$schema': 'https://opencode.ai/config.json',
    if (chain.isNotEmpty) 'model': chain.first,
    if (chain.length > 1) 'small_model': chain[1],
    'provider': providers,
  };
  return const JsonEncoder.withIndent('  ').convert(config);
}

/// The OpenAI-compatible root of a catalogue detail.
///
/// Gemini's catalogue base URL is its native root (`.../v1beta`); its
/// OpenAI-compatible surface lives one segment deeper.
String _openAiBaseUrl(ModelDetail detail) {
  final base = _stripTrailingSlash(detail.baseUrl);
  if (base.endsWith('/v1beta') &&
      detail.apiFormat.toLowerCase().contains('openai')) {
    return '$base/openai';
  }
  return base;
}

String _stripTrailingSlash(String value) {
  var end = value.length;
  while (end > 1 && value[end - 1] == '/') {
    end--;
  }
  return value.substring(0, end);
}
