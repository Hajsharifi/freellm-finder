import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';

/// Parser for OpenRouter's live models API (`GET /api/v1/models`).
///
/// The response has the shape:
/// ```json
/// {
///   "data": [
///     {
///       "id": "nvidia/nemotron-3.5-super-vl:free",
///       "name": "NVIDIA: Nemotron 3.5 Super VL (free)",
///       "created": 1792076662,
///       "context_length": 1000000,
///       "architecture": {
///         "input_modalities": ["text", "image", "video"]
///       },
///       "pricing": { "prompt": "0", "completion": "0" }
///     }
///   ]
/// }
/// ```
///
/// Only free models are returned: an entry qualifies when its prompt price is
/// the string `"0"` or its id carries the `:free` suffix.
class OpenRouterSource {
  /// Parses the raw JSON body into a list of free [FreeModel]s.
  static List<FreeModel> parse(String body) {
    final jsonMap = jsonDecode(body) as Map<String, dynamic>;
    final modelsJson = jsonMap['data'] as List<dynamic>? ?? const [];

    return modelsJson
        .cast<Map<String, dynamic>>()
        .where(_isFree)
        .map(_toFreeModel)
        .toList();
  }

  static bool _isFree(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final pricing = json['pricing'] as Map<String, dynamic>? ?? const {};
    return pricing['prompt'] == '0' || id.endsWith(':free');
  }

  static FreeModel _toFreeModel(Map<String, dynamic> json) {
    final id = (json['id'] as String? ?? '').trim();
    final providerSlug = id.contains('/') ? id.split('/').first : id;

    return FreeModel(
      rowId: id,
      providerSlug: providerSlug,
      providerName: providerSlug,
      displayName: (json['name'] as String? ?? '').trim(),
      detailPath: '',
      contextTokens: _asInt(json['context_length']),
      modalities: _parseModalities(json['architecture']),
      noCreditCard: true,
      verified: false,
      free: true,
      releasedAt: _parseReleasedAt(json['created']),
      statusText: 'Unknown',
    );
  }

  static Set<String> _parseModalities(Object? architecture) {
    if (architecture is! Map<String, dynamic>) return <String>{};
    final raw = architecture['input_modalities'];
    if (raw is! List<dynamic>) return <String>{};
    return raw
        .whereType<String>()
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toSet();
  }

  static int? _asInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  static DateTime? _parseReleasedAt(Object? raw) {
    final epochSeconds = _asInt(raw);
    if (epochSeconds == null || epochSeconds <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      epochSeconds * 1000,
      isUtc: true,
    );
  }
}
