import 'dart:convert';

import 'package:freellm_finder/data/models/provider_info.dart';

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
}
