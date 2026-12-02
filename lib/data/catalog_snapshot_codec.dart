import 'dart:convert';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';

/// Decoded contents of a bundled catalog snapshot asset.
class CatalogSnapshotData {
  const CatalogSnapshotData({
    required this.providers,
    required this.models,
    this.sourceUpdatedAt,
  });

  final List<ProviderInfo> providers;
  final List<FreeModel> models;
  final DateTime? sourceUpdatedAt;
}

/// JSON codec for the bundled `assets/catalog_snapshot.json` file.
///
/// This lives outside the repository so the snapshot generator in `tool/` can
/// reuse it without pulling in Flutter-only imports.
class CatalogSnapshotCodec {
  const CatalogSnapshotCodec._();

  static String encode(CatalogSnapshotData data) {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'sourceUpdatedAt': data.sourceUpdatedAt?.toUtc().toIso8601String(),
      'providers': data.providers.map(encodeProvider).toList(),
      'models': data.models.map(encodeModel).toList(),
    });
  }

  static CatalogSnapshotData decode(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final providersJson = json['providers'] as List<dynamic>? ?? const [];
    final modelsJson = json['models'] as List<dynamic>? ?? const [];

    return CatalogSnapshotData(
      providers: providersJson
          .cast<Map<String, dynamic>>()
          .map(decodeProvider)
          .toList(),
      models: modelsJson.cast<Map<String, dynamic>>().map(decodeModel).toList(),
      sourceUpdatedAt: _parseDate(json['sourceUpdatedAt']),
    );
  }

  static Map<String, dynamic> encodeProvider(ProviderInfo provider) {
    return <String, dynamic>{
      'slug': provider.slug,
      'name': provider.name,
      'baseUrl': provider.baseUrl,
      'apiKeyUrl': provider.apiKeyUrl,
      'status': provider.status,
      'freeModelsCount': provider.freeModelsCount,
      'verifiedProtocols': provider.verifiedProtocols,
    };
  }

  static ProviderInfo decodeProvider(Map<String, dynamic> json) {
    return ProviderInfo(
      slug: json['slug'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String?,
      apiKeyUrl: json['apiKeyUrl'] as String?,
      status: json['status'] as String,
      freeModelsCount: json['freeModelsCount'] as int,
      verifiedProtocols:
          (json['verifiedProtocols'] as List<dynamic>? ?? const [])
              .map((value) => value as String)
              .toList(),
    );
  }

  static Map<String, dynamic> encodeModel(FreeModel model) {
    final modalities = model.modalities.toList()..sort();
    return <String, dynamic>{
      'rowId': model.rowId,
      'providerSlug': model.providerSlug,
      'providerName': model.providerName,
      'displayName': model.displayName,
      'detailPath': model.detailPath,
      'score': model.score,
      'contextTokens': model.contextTokens,
      'modalities': modalities,
      'rateLimitText': model.rateLimitText,
      'noCreditCard': model.noCreditCard,
      'verified': model.verified,
      'free': model.free,
      'releasedAt': model.releasedAt?.toUtc().toIso8601String(),
      'statusText': model.statusText,
    };
  }

  static FreeModel decodeModel(Map<String, dynamic> json) {
    return FreeModel(
      rowId: json['rowId'] as String,
      providerSlug: json['providerSlug'] as String,
      providerName: json['providerName'] as String,
      displayName: json['displayName'] as String,
      detailPath: json['detailPath'] as String,
      score: json['score'] as int?,
      contextTokens: json['contextTokens'] as int?,
      modalities: (json['modalities'] as List<dynamic>? ?? const [])
          .map((value) => value as String)
          .toSet(),
      rateLimitText: json['rateLimitText'] as String?,
      noCreditCard: json['noCreditCard'] as bool,
      verified: json['verified'] as bool,
      free: json['free'] as bool,
      releasedAt: _parseDate(json['releasedAt']),
      statusText: json['statusText'] as String,
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim())?.toUtc();
  }
}
