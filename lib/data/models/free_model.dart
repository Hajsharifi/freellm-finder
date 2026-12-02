/// Domain model representing a free model from a provider.
/// Basic stub for now - will be expanded in Task 2.
class FreeModel {
  const FreeModel({
    required this.id,
    required this.name,
    required this.providerSlug,
    this.contextLength,
    this.capabilities,
    this.endpoint,
  });

  final String id;
  final String name;
  final String providerSlug;
  final int? contextLength;
  final List<String>? capabilities;
  final String? endpoint;

  factory FreeModel.fromJson(Map<String, dynamic> json) {
    return FreeModel(
      id: json['id'] as String,
      name: json['name'] as String,
      providerSlug: json['provider_slug'] as String,
      contextLength: json['context_length'] as int?,
      capabilities: (json['capabilities'] as List<dynamic>?)?.map((e) => e as String).toList(),
      endpoint: json['endpoint'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FreeModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          providerSlug == other.providerSlug &&
          contextLength == other.contextLength &&
          _listEquals(capabilities, other.capabilities) &&
          endpoint == other.endpoint;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      providerSlug.hashCode ^
      contextLength.hashCode ^
      capabilities.hashCode ^
      endpoint.hashCode;

  @override
  String toString() =>
      'FreeModel(id: $id, name: $name, providerSlug: $providerSlug, '
      'contextLength: $contextLength, capabilities: $capabilities, endpoint: $endpoint)';

  static bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}