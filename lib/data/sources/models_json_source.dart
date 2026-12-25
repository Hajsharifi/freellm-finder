import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/source_updated_at.dart';

/// Parser for the thin `models.json` catalog published by
/// https://github.com/open-free-llm-api/free-llm-models.
///
/// The document has the shape:
/// ```json
/// {
///   "updated": "2026-10-18",
///   "source": "https://freellm.net",
///   "count": 537,
///   "models": [
///     {
///       "id": "aion-1-0",
///       "name": "aion-1.0",
///       "provider": "unknown",
///       "supportsTools": false,
///       "supportsJson": false,
///       "released": "2025-02-04T19:32:37.000Z"
///     }
///   ]
/// }
/// ```
///
/// This source carries no detail pages, scores, context windows or rate
/// limits, so those fields are left empty/`null`.
class ModelsJsonSource {
  /// Parses the raw JSON body into a list of [FreeModel].
  static List<FreeModel> parse(String body) {
    final jsonMap = jsonDecode(body) as Map<String, dynamic>;
    final modelsJson = jsonMap['models'] as List<dynamic>? ?? const [];

    return modelsJson.cast<Map<String, dynamic>>().map(_toFreeModel).toList();
  }

  /// The `updated` date the fallback document claims, or null when absent.
  static DateTime? parseUpdatedAt(String body) {
    final jsonMap = jsonDecode(body) as Map<String, dynamic>;
    return parseSourceUpdatedAt(jsonMap['updated']);
  }

  static FreeModel _toFreeModel(Map<String, dynamic> json) {
    final id = (json['id'] as String? ?? '').trim();
    final provider = (json['provider'] as String? ?? '').trim();

    return FreeModel(
      rowId: id,
      providerSlug: provider,
      providerName: provider,
      displayName: (json['name'] as String? ?? '').trim(),
      detailPath: '',
      modalities: const <String>{},
      noCreditCard: true,
      verified: false,
      free: true,
      releasedAt: _parseReleasedAt(json['released']),
      statusText: 'Unknown',
    );
  }

  static DateTime? _parseReleasedAt(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim())?.toUtc();
  }
}
