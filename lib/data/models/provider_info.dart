/// Domain model representing a free LLM provider from the status.json catalog.
class ProviderInfo {
  const ProviderInfo({
    required this.slug,
    required this.name,
    this.baseUrl,
    this.apiKeyUrl,
    required this.status,
    required this.freeModelsCount,
    required this.verifiedProtocols,
  });

  final String slug;
  final String name;
  final String? baseUrl;
  final String? apiKeyUrl;
  final String status;
  final int freeModelsCount;
  final List<String> verifiedProtocols;

  /// Creates a [ProviderInfo] from a JSON map.
  factory ProviderInfo.fromJson(Map<String, dynamic> json) {
    return ProviderInfo(
      slug: json['slug'] as String,
      name: json['provider'] as String,
      baseUrl: _normalizeUrl(json['base_url']),
      apiKeyUrl: _normalizeUrl(json['api_key_url']),
      status: json['status'] as String,
      freeModelsCount: json['free_models_count'] as int,
      verifiedProtocols: (json['verified_protocols'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );
  }

  static String? _normalizeUrl(dynamic value) {
    if (value == null) return null;
    final str = value as String;
    return str.isEmpty ? null : str;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProviderInfo &&
          runtimeType == other.runtimeType &&
          slug == other.slug &&
          name == other.name &&
          baseUrl == other.baseUrl &&
          apiKeyUrl == other.apiKeyUrl &&
          status == other.status &&
          freeModelsCount == other.freeModelsCount &&
          _listEquals(verifiedProtocols, other.verifiedProtocols);

  @override
  int get hashCode =>
      slug.hashCode ^
      name.hashCode ^
      baseUrl.hashCode ^
      apiKeyUrl.hashCode ^
      status.hashCode ^
      freeModelsCount.hashCode ^
      verifiedProtocols.hashCode;

  @override
  String toString() =>
      'ProviderInfo(slug: $slug, name: $name, baseUrl: $baseUrl, '
      'apiKeyUrl: $apiKeyUrl, status: $status, freeModelsCount: $freeModelsCount, '
      'verifiedProtocols: $verifiedProtocols)';

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}