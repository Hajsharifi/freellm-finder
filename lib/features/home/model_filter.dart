import 'package:freellm_finder/data/models/free_model.dart';

/// Sort order for the home model list.
enum ModelSort {
  score,
  context,
  released,
  rateLimit,
  name,
}

/// Immutable filter state for the home model list.
class ModelFilter {
  const ModelFilter({
    this.providerSlugs = const <String>{},
    this.noCreditCardOnly = false,
    this.verifiedOnly = false,
    this.favoritesOnly = false,
    this.modalities = const <String>{},
    this.query = '',
    this.sort = ModelSort.score,
  });

  /// Selected provider slugs. Empty means "all providers".
  final Set<String> providerSlugs;

  /// When true, only models usable without a credit card are shown.
  final bool noCreditCardOnly;

  /// When true, only manually verified models are shown.
  final bool verifiedOnly;

  /// When true, only starred models are shown.
  final bool favoritesOnly;

  /// Selected modalities. Empty means "any modality"; otherwise a model must
  /// declare at least one of the selected modalities.
  final Set<String> modalities;

  /// Free-text search over model and provider names.
  final String query;

  /// Order in which the filtered models are returned.
  final ModelSort sort;

  bool get isEmpty =>
      providerSlugs.isEmpty &&
      !noCreditCardOnly &&
      !verifiedOnly &&
      !favoritesOnly &&
      modalities.isEmpty &&
      query.trim().isEmpty &&
      sort == ModelSort.score;

  bool get isActive => !isEmpty;

  ModelFilter copyWith({
    Set<String>? providerSlugs,
    bool? noCreditCardOnly,
    bool? verifiedOnly,
    bool? favoritesOnly,
    Set<String>? modalities,
    String? query,
    ModelSort? sort,
  }) {
    return ModelFilter(
      providerSlugs: providerSlugs ?? this.providerSlugs,
      noCreditCardOnly: noCreditCardOnly ?? this.noCreditCardOnly,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      modalities: modalities ?? this.modalities,
      query: query ?? this.query,
      sort: sort ?? this.sort,
    );
  }

  /// Applies this filter to [models] and returns a sorted copy.
  ///
  /// [favorites] is the set of starred row IDs; it is only consulted when
  /// [favoritesOnly] is true.
  List<FreeModel> apply(
    Iterable<FreeModel> models, {
    Set<String> favorites = const <String>{},
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final result = models.where((model) {
      if (providerSlugs.isNotEmpty &&
          !providerSlugs.contains(model.providerSlug)) {
        return false;
      }
      if (noCreditCardOnly && !model.noCreditCard) return false;
      if (verifiedOnly && !model.verified) return false;
      if (favoritesOnly && !favorites.contains(model.rowId)) return false;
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

    result.sort(_comparator);
    return result;
  }

  int _comparator(FreeModel a, FreeModel b) {
    switch (sort) {
      case ModelSort.score:
        return _compareNullableDesc(a.score, b.score, a, b);
      case ModelSort.context:
        return _compareNullableDesc(
          a.contextTokens,
          b.contextTokens,
          a,
          b,
        );
      case ModelSort.released:
        return _compareNullableDesc(
          a.releasedAt?.millisecondsSinceEpoch,
          b.releasedAt?.millisecondsSinceEpoch,
          a,
          b,
        );
      case ModelSort.rateLimit:
        return _compareNullableDesc(
          _rateLimitValue(a.rateLimitText),
          _rateLimitValue(b.rateLimitText),
          a,
          b,
        );
      case ModelSort.name:
        return _byName(a, b);
    }
  }

  static int _compareNullableDesc(
    num? a,
    num? b,
    FreeModel modelA,
    FreeModel modelB,
  ) {
    if (a == null && b == null) return _byName(modelA, modelB);
    if (a == null) return 1;
    if (b == null) return -1;
    final byValue = b.compareTo(a);
    if (byValue != 0) return byValue;
    return _byName(modelA, modelB);
  }

  static int _byName(FreeModel a, FreeModel b) =>
      a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());

  /// Extracts the first integer from a rate-limit string such as
  /// `200 req/day (free tier)`. Returns null when no number is present.
  static int? _rateLimitValue(String? text) {
    if (text == null) return null;
    final match = RegExp(r'\d+').firstMatch(text);
    if (match == null) return null;
    return int.tryParse(match.group(0)!);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModelFilter &&
          runtimeType == other.runtimeType &&
          _setEquals(providerSlugs, other.providerSlugs) &&
          noCreditCardOnly == other.noCreditCardOnly &&
          verifiedOnly == other.verifiedOnly &&
          favoritesOnly == other.favoritesOnly &&
          _setEquals(modalities, other.modalities) &&
          query == other.query &&
          sort == other.sort;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(providerSlugs),
        noCreditCardOnly,
        verifiedOnly,
        favoritesOnly,
        Object.hashAllUnordered(modalities),
        query,
        sort,
      );

  static bool _setEquals<T>(Set<T> a, Set<T> b) {
    if (a.length != b.length) return false;
    for (final value in a) {
      if (!b.contains(value)) return false;
    }
    return true;
  }
}
