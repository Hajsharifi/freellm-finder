import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// The value of the `key` field of an exported tool configuration.
///
/// The exported text is meant to be pasted into a tool that reads the key from
/// an environment variable, so the real key never travels in the clipboard and
/// never reaches the backup.
const String toolConfigKeyPlaceholder = r'$FREELLM_API_KEY';

/// A copy-ready configuration for a third-party AI tool.
///
/// The shape follows what the common tools accept: a display name, the
/// provider's base URL, the model id, the API flavour and the key. Only the key
/// is a placeholder — everything else is the real value.
class ToolConfig {
  const ToolConfig({
    required this.name,
    required this.baseUrl,
    required this.modelId,
    required this.api,
  });

  /// Parses a configuration from its JSON map.
  ///
  /// Used by the paste-back path so a config edited by hand can be reloaded.
  factory ToolConfig.fromJson(Map<String, dynamic> json) {
    return ToolConfig(
      name: (json['name'] ?? '').toString(),
      baseUrl: _normalizeBaseUrl((json['base_url'] ?? '').toString()),
      modelId: (json['model'] ?? '').toString(),
      api: (json['api'] ?? 'openai').toString(),
    );
  }

  /// The display name shown in the tool.
  final String name;

  /// The provider's API root, without a trailing slash.
  final String baseUrl;

  /// The model id the tool should send.
  final String modelId;

  /// The API flavour: `openai`, `gemini` or `cohere`.
  final String api;

  /// The placeholder the exported config carries instead of a real key.
  String get keyPlaceholder => toolConfigKeyPlaceholder;

  /// The configuration as a JSON map, in the order a human expects to read it.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'base_url': baseUrl,
      'model': modelId,
      'api': api,
      'key': toolConfigKeyPlaceholder,
    };
  }

  /// The configuration as a single-line JSON string, ready for a clipboard.
  String toJson() => jsonEncode(toMap());
}

/// Builds a [ToolConfig] for a live or catalogue model.
///
/// The catalogue entry alone is not enough: the tool needs a base URL and an
/// API format, and only the model's [ModelDetail] carries them. Without a
/// detail there is nothing to export, so the answer is `null` and the caller
/// hides the button instead of copying a half configuration.
ToolConfig? toolConfigForModel(
  FreeModel model, {
  ModelDetail? detail,
}) {
  if (detail == null) return null;
  return buildToolConfig(
    name: model.displayName,
    baseUrl: detail.baseUrl,
    modelId: detail.modelId,
    apiFormat: detail.apiFormat,
    providerSlug: model.providerSlug,
  );
}

/// Builds a [ToolConfig] for a live model the app tested itself.
///
/// A live model is used through the provider that answered for it, so the
/// provider's own base URL and format are the ones that work.
ToolConfig toolConfigForLiveModel({
  required String providerName,
  required String providerSlug,
  required String modelId,
  required String baseUrl,
  required String apiFormat,
  List<String> verifiedProtocols = const <String>[],
}) {
  return buildToolConfig(
    name: '$providerName / $modelId',
    baseUrl: baseUrl,
    modelId: modelId,
    apiFormat: apiFormat,
    providerSlug: providerSlug,
    verifiedProtocols: verifiedProtocols,
  );
}

/// Builds a [ToolConfig] from the catalogue details of a model.
///
/// [apiFormat] is the provider's API format from the catalogue. When it is
/// missing (a custom provider without a declared format), [providerSlug] and
/// [verifiedProtocols] decide, exactly as [resolveProtocol] decides for probes:
/// there is one place that knows which API a provider speaks.
ToolConfig buildToolConfig({
  required String name,
  required String baseUrl,
  required String modelId,
  String? apiFormat,
  String providerSlug = '',
  List<String> verifiedProtocols = const <String>[],
}) {
  return ToolConfig(
    name: name,
    baseUrl: _normalizeBaseUrl(baseUrl),
    modelId: modelId,
    api: apiWireName(
      resolveProtocol(
        apiFormat: apiFormat,
        providerSlug: providerSlug,
        verifiedProtocols: verifiedProtocols,
      ),
    ),
  );
}

/// The wire name of [protocol], as it appears in exported configs.
String apiWireName(ProviderProtocol protocol) {
  switch (protocol) {
    case ProviderProtocol.openAi:
      return 'openai';
    case ProviderProtocol.gemini:
      return 'gemini';
    case ProviderProtocol.cohere:
      return 'cohere';
  }
}

/// Strips a trailing slash so a joined path cannot become `//chat/completions`.
String _normalizeBaseUrl(String baseUrl) {
  final trimmed = baseUrl.trim();
  if (trimmed.isEmpty) return trimmed;
  if (trimmed.length == 1) return trimmed;
  var end = trimmed.length;
  while (end > 1 && trimmed[end - 1] == '/') {
    end--;
  }
  return trimmed.substring(0, end);
}
