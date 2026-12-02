import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/home/model_filter.dart';

FreeModel _model({
  required String rowId,
  String displayName = 'Model',
  int? score,
  int? contextTokens,
  DateTime? releasedAt,
  String? rateLimitText,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: 'p',
    providerName: 'P',
    displayName: displayName,
    detailPath: rowId,
    score: score,
    contextTokens: contextTokens,
    modalities: const {'text'},
    rateLimitText: rateLimitText,
    noCreditCard: true,
    verified: false,
    free: true,
    releasedAt: releasedAt,
    statusText: 'Online',
  );
}

void main() {
  test('favoritesOnly keeps only starred models', () {
    final models = [_model(rowId: 'a'), _model(rowId: 'b')];

    final result = const ModelFilter(favoritesOnly: true)
        .apply(models, favorites: const {'a'});

    expect(result.map((model) => model.rowId), ['a']);
  });

  test('sorts by context descending with nulls last', () {
    final models = [
      _model(rowId: 'small', contextTokens: 1000),
      _model(rowId: 'big', contextTokens: 1000000),
      _model(rowId: 'none'),
    ];

    final result = const ModelFilter(sort: ModelSort.context).apply(models);

    expect(result.map((model) => model.rowId), ['big', 'small', 'none']);
  });

  test('sorts by release date descending', () {
    final models = [
      _model(rowId: 'old', releasedAt: DateTime.utc(2025, 1, 1)),
      _model(rowId: 'new', releasedAt: DateTime.utc(2026, 1, 1)),
    ];

    final result = const ModelFilter(sort: ModelSort.released).apply(models);

    expect(result.map((model) => model.rowId), ['new', 'old']);
  });

  test('sorts by rate limit descending with nulls last', () {
    final models = [
      _model(rowId: 'low', rateLimitText: '20 req/day'),
      _model(rowId: 'high', rateLimitText: '200 req/day'),
      _model(rowId: 'none'),
    ];

    final result = const ModelFilter(sort: ModelSort.rateLimit).apply(models);

    expect(result.map((model) => model.rowId), ['high', 'low', 'none']);
  });

  test('sorts by name ascending', () {
    final models = [
      _model(rowId: 'b', displayName: 'Beta'),
      _model(rowId: 'a', displayName: 'Alpha'),
    ];

    final result = const ModelFilter(sort: ModelSort.name).apply(models);

    expect(result.map((model) => model.rowId), ['a', 'b']);
  });
}
