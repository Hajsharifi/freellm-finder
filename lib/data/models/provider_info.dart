/// Domain model representing a free LLM provider from the status.json catalog.
///
/// The same type also describes user-defined ("custom") providers, which set
/// [isCustom] and carry their own [apiFormat], [modelIds] and [authHeader].
class ProviderInfo {
  const ProviderInfo({
    required this.slug,
    required this.name,
    this.baseUrl,
    this.apiKeyUrl,
    required this.status,
    required this.freeModelsCount,
    required this.verifiedProtocols,
    this.isCustom = false,
    this.apiFormat,
    this.modelIds = const <String>[],
    this.authHeader,
    this.requiresKey = true,
  });

  final String slug;
  final String name;
  final String? baseUrl;
  final String? apiKeyUrl;
  final String status;
  final int freeModelsCount;
  final List<String> verifiedProtocols;

  /// Whether the user defined this provider instead of it coming from the
  /// bundled catalog.
  final bool isCustom;

  /// The API dialect, e.g. `OpenAI Chat Completions`. Null for catalog
  /// providers, whose format is derived from their slug.
  final String? apiFormat;

  /// Model IDs the user entered by hand. Empty means "discover from
  /// `/models`".
  final List<String> modelIds;

  /// The name of a custom authentication header, e.g. `x-api-key`. Null means
  /// `Authorization: Bearer`.
  final String? authHeader;

  /// Whether the provider needs an API key at all.
  final bool requiresKey;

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

  /// Returns a copy with the given fields replaced.
  ProviderInfo copyWith({
    String? slug,
    String? name,
    String? baseUrl,
    String? apiKeyUrl,
    String? status,
    int? freeModelsCount,
    List<String>? verifiedProtocols,
    bool? isCustom,
    String? apiFormat,
    List<String>? modelIds,
    String? authHeader,
    bool? requiresKey,
  }) {
    return ProviderInfo(
      slug: slug ?? this.slug,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKeyUrl: apiKeyUrl ?? this.apiKeyUrl,
      status: status ?? this.status,
      freeModelsCount: freeModelsCount ?? this.freeModelsCount,
      verifiedProtocols: verifiedProtocols ?? this.verifiedProtocols,
      isCustom: isCustom ?? this.isCustom,
      apiFormat: apiFormat ?? this.apiFormat,
      modelIds: modelIds ?? this.modelIds,
      authHeader: authHeader ?? this.authHeader,
      requiresKey: requiresKey ?? this.requiresKey,
    );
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
          isCustom == other.isCustom &&
          apiFormat == other.apiFormat &&
          authHeader == other.authHeader &&
          requiresKey == other.requiresKey &&
          _listEquals(verifiedProtocols, other.verifiedProtocols) &&
          _listEquals(modelIds, other.modelIds);

  @override
  int get hashCode => Object.hash(
        slug,
        name,
        baseUrl,
        apiKeyUrl,
        status,
        freeModelsCount,
        isCustom,
        apiFormat,
        authHeader,
        requiresKey,
        Object.hashAll(verifiedProtocols),
        Object.hashAll(modelIds),
      );

  @override
  String toString() =>
      'ProviderInfo(slug: $slug, name: $name, baseUrl: $baseUrl, '
      'apiKeyUrl: $apiKeyUrl, status: $status, freeModelsCount: $freeModelsCount, '
      'verifiedProtocols: $verifiedProtocols, isCustom: $isCustom, '
      'apiFormat: $apiFormat, modelIds: $modelIds, authHeader: $authHeader, '
      'requiresKey: $requiresKey)';

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
