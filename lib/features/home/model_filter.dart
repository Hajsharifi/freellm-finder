import 'package:freellm_finder/data/models/free_model.dart';

/// Immutable filter state for the home model list.
class ModelFilter {
  const ModelFilter({
    this.providerSlugs = const <String>{},
    this.noCreditCardOnly = false,
    this.verifiedOnly = false,
    this.modalities = const <String>{},
    this.query = '',
  });

  /// Selected provider slugs. Empty means "all providers".
  final Set<String> providerSlugs;

  /// When true, only models usable without a credit card are shown.
  final bool noCreditCardOnly;

  /// When true, only manually verified models are shown.
  final bool verifiedOnly;

  /// Selected modalities. Empty means "any modality"; otherwise a model must
  /// declare at least one of the selected modalities.
  final Set<String> modalities;

  /// Free-text search over model and provider names.
  final String query;

  bool get isEmpty =>
      providerSlugs.isEmpty &&
      !noCreditCardOnly &&
      !verifiedOnly &&
      modalities.isEmpty &&
      query.trim().isEmpty;

  bool get isActive => !isEmpty;

  ModelFilter copyWith({
    Set<String>? providerSlugs,
    bool? noCreditCardOnly,
    bool? verifiedOnly,
    Set<String>? modalities,
    String? query,
  }) {
    return ModelFilter(
      providerSlugs: providerSlugs ?? this.providerSlugs,
      noCreditCardOnly: noCreditCardOnly ?? this.noCreditCardOnly,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      modalities: modalities ?? this.modalities,
      query: query ?? this.query,
    );
  }

  /// Applies this filter to [models] and returns a score-sorted copy.
  List<FreeModel> apply(Iterable<FreeModel> models) {
    final normalizedQuery = query.trim().toLowerCase();
    final result = models.where((model) {
      if (providerSlugs.isNotEmpty &&
          !providerSlugs.contains(model.providerSlug)) {
        return false;
      }
      if (noCreditCardOnly && !model.noCreditCard) return false;
      if (verifiedOnly && !model.verified) return false;
      if (modalities.isNotEmpty && !model.modalities.any(modalities.contains)) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final haystack = '${model.displayName} ${model.providerName} '
                '${model.providerSlug}'
            .toLowerCase();
        if (!haystack.contains(normalizedQuery)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      final byScore = (b.score ?? -1).compareTo(a.score ?? -1);
      if (byScore != 0) return byScore;
      return a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          );
    });
    return result;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModelFilter &&
          runtimeType == other.runtimeType &&
          _setEquals(providerSlugs, other.providerSlugs) &&
          noCreditCardOnly == other.noCreditCardOnly &&
          verifiedOnly == other.verifiedOnly &&
          _setEquals(modalities, other.modalities) &&
          query == other.query;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(providerSlugs),
        noCreditCardOnly,
        verifiedOnly,
        Object.hashAllUnordered(modalities),
        query,
      );

  static bool _setEquals<T>(Set<T> a, Set<T> b) {
    if (a.length != b.length) return false;
    for (final value in a) {
      if (!b.contains(value)) return false;
    }
    return true;
  }
}
