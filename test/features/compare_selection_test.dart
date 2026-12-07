import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/features/compare/compare_screen.dart';

FreeModel _model(String rowId) {
  return FreeModel(
    rowId: rowId,
    providerSlug: 'openrouter',
    providerName: 'OpenRouter',
    displayName: 'Model $rowId',
    detailPath: rowId,
    modalities: const <String>{'text'},
    noCreditCard: true,
    verified: false,
    free: true,
    statusText: 'Online',
  );
}

CatalogSnapshot _snapshot(List<FreeModel> models) {
  return CatalogSnapshot(
    providers: const <ProviderInfo>[],
    models: models,
    sourceUpdatedAt: null,
    isStale: false,
    staleReason: null,
  );
}

void main() {
  group('CompareSelection', () {
    test('picking a model adds it in order', () {
      final selection =
          const CompareSelection.empty().toggle('a').toggle('b').toggle('c');

      expect(selection.rowIds, <String>['a', 'b', 'c']);
      expect(selection.canAdd, isFalse);
    });

    test('a picked model is removed when it is picked again', () {
      final selection =
          const CompareSelection.empty().toggle('a').toggle('b').toggle('a');

      expect(selection.rowIds, <String>['b']);
    });

    test('the fourth model is refused', () {
      final full =
          const CompareSelection.empty().toggle('a').toggle('b').toggle('c');

      expect(full.toggle('d'), same(full));
    });

    test('clearing forgets the pick', () {
      final selection = const CompareSelection.empty().toggle('a').clear();

      expect(selection.isEmpty, isTrue);
    });

    test('the re-picked model moves to the end', () {
      final selection = const CompareSelection.empty()
          .toggle('a')
          .toggle('b')
          .toggle('a')
          .toggle('a');

      // 'a' is removed and added again, so it is the last entry.
      expect(selection.rowIds.last, 'a');
    });
  });

  group('compareRows', () {
    test('every line has one value per model', () {
      final models = [_model('a'), _model('b'), _model('c')];

      for (final row in compareRows(models)) {
        expect(row.values, hasLength(models.length), reason: row.label);
      }
    });

    test('an empty comparison has no rows at all', () {
      expect(compareRows(const <FreeModel>[]), isEmpty);
    });

    test('a model that needs a card says so', () {
      const withCard = FreeModel(
        rowId: 'a',
        providerSlug: 'openrouter',
        providerName: 'OpenRouter',
        displayName: 'Model A',
        detailPath: 'a',
        modalities: <String>{'text'},
        noCreditCard: false,
        verified: false,
        free: true,
        statusText: 'Online',
      );
      final model = _model('b');

      final rows = compareRows([withCard, model]);
      final card = rows.firstWhere((row) => row.label == 'کارت اعتباری');

      expect(card.values.first, contains('کارت'));
      expect(card.values.last, contains('بدون'));
    });

    test('the score of a model without one is a dash', () {
      final rows = compareRows([_model('a')]);
      final score = rows.firstWhere((row) => row.label == 'امتیاز');

      expect(score.values.single, '—');
    });

    test('the context window of a model without one is a dash', () {
      final rows = compareRows([_model('a')]);
      final context = rows.firstWhere((row) => row.label == 'زنجیرهٔ زمینه');

      expect(context.values.single, '—');
    });
  });

  group('modelInSnapshot', () {
    test('a picked row ID finds its model', () {
      final model = _model('/models/openrouter/a');

      expect(
          modelInSnapshot(_snapshot([model]), '/models/openrouter/a'), model);
    });

    test('a row ID that is not in the snapshot is not found', () {
      expect(
        modelInSnapshot(_snapshot([_model('a')]), 'missing'),
        isNull,
      );
      expect(modelInSnapshot(null, 'a'), isNull);
    });
  });
}
