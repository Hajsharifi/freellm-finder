import 'dart:convert';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/source_updated_at.dart';

/// Parser for the freellm status.json catalog format.
class StatusJsonSource {
  /// Parses the raw JSON body from status.json into a list of [ProviderInfo].
  static List<ProviderInfo> parse(String body) {
    final jsonMap = jsonDecode(body) as Map<String, dynamic>;
    final providersJson = jsonMap['providers'] as List<dynamic>;

    return providersJson
        .map((p) => ProviderInfo.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  /// The catalog date the source itself claims (`catalog_updated_at`, falling
  /// back to `generated_at`), or null when it publishes neither.
  static DateTime? parseUpdatedAt(String body) {
    final jsonMap = jsonDecode(body) as Map<String, dynamic>;
    return parseSourceUpdatedAt(jsonMap['catalog_updated_at']) ??
        parseSourceUpdatedAt(jsonMap['generated_at']);
  }
}
