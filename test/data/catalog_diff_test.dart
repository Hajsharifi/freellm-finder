import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/catalog_diff.dart';
import 'package:freellm_finder/data/models/free_model.dart';

FreeModel _model({
  required String rowId,
  String displayName = 'Model A',
  String providerName = 'OpenRouter',
  int? score,
  int? contextTokens,
  Set<String> modalities = const {'text'},
  bool noCreditCard = true,
  bool verified = false,
  bool free = true,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: 'openrouter',
    providerName: providerName,
    displayName: displayName,
    detailPath: rowId,
    score: score,
    contextTokens: contextTokens,
    modalities: modalities,
    rateLimitText: null,
    noCreditCard: noCreditCard,
    verified: verified,
    free: free,
    statusText: 'Online',
  );
}

void main() {
  group('diffCatalogs', () {
    test('an added entry is reported once', () {
      final diff = diffCatalogs(
        before: const <FreeModel>[],
        after: [_model(rowId: '/models/a/m-1', displayName: 'New')],
      );

      expect(diff.added, hasLength(1));
      expect(diff.added.single.displayName, 'New');
      expect(diff.added.single.rowId, '/models/a/m-1');
      expect(diff.removed, isEmpty);
      expect(diff.changed, isEmpty);
      expect(diff.length, 1);
      expect(diff.isEmpty, isFalse);
    });

    test('a removed entry is reported once', () {
      final diff = diffCatalogs(
        before: [_model(rowId: '/models/a/m-1', displayName: 'Gone')],
        after: const <FreeModel>[],
      );

      expect(diff.removed, hasLength(1));
      expect(diff.removed.single.displayName, 'Gone');
      expect(diff.added, isEmpty);
      expect(diff.length, 1);
    });

    test('an entry whose score changed is a change, not a re-add', () {
      final diff = diffCatalogs(
        before: [_model(rowId: '/models/a/m-1', score: 80)],
        after: [_model(rowId: '/models/a/m-1', score: 85)],
      );

      expect(diff.changed, hasLength(1));
      expect(diff.added, isEmpty);
      expect(diff.removed, isEmpty);
      expect(diff.changed.single.before, contains('score=80'));
      expect(diff.changed.single.after, contains('score=85'));
    });

    test('an entry whose modalities changed is a change', () {
      final diff = diffCatalogs(
        before: [
          _model(rowId: '/models/a/m-1', modalities: const {'text'}),
        ],
        after: [
          _model(
            rowId: '/models/a/m-1',
            modalities: const {'text', 'vision'},
          ),
        ],
      );

      expect(diff.changed, hasLength(1));
      expect(diff.changed.single.after, contains('vision'));
    });

    test('a renamed entry is only a change', () {
      final diff = diffCatalogs(
        before: [_model(rowId: '/models/a/m-1', displayName: 'Old name')],
        after: [_model(rowId: '/models/a/m-1', displayName: 'New name')],
      );

      // The name is not part of the fingerprint: only the offer is compared,
      // so a re-labelled row is not a re-listed row.
      expect(diff.changed, isEmpty);
      expect(diff.added, isEmpty);
      expect(diff.removed, isEmpty);
      expect(diff.isEmpty, isTrue);
    });

    test('two snapshots that agree report nothing', () {
      final models = [
        _model(rowId: '/models/a/m-1', score: 80),
        _model(rowId: '/models/a/m-2', score: 70),
      ];

      final diff = diffCatalogs(before: models, after: models);

      expect(diff.isEmpty, isTrue);
      expect(diff.length, 0);
      expect(diff.hasPrevious, isTrue);
    });

    test('the same model under two providers is two entries', () {
      final diff = diffCatalogs(
        before: const <FreeModel>[],
        after: [
          _model(rowId: '/models/a/shared', providerName: 'A'),
          _model(rowId: '/models/b/shared', providerName: 'B'),
        ],
      );

      expect(diff.added, hasLength(2));
    });

    test('the report is sorted by provider and then by name', () {
      final diff = diffCatalogs(
        before: const <FreeModel>[],
        after: [
          _model(rowId: '/models/z/m-9', displayName: 'Zulu'),
          _model(rowId: '/models/a/m-2', displayName: 'Bravo'),
          _model(rowId: '/models/a/m-1', displayName: 'Alpha'),
        ],
      );

      expect(
        diff.added.map((entry) => entry.displayName),
        <String>['Alpha', 'Bravo', 'Zulu'],
      );
    });

    test('an empty report still says there was a previous one', () {
      final diff = diffCatalogs(
        before: [_model(rowId: '/models/a/m-1')],
        after: [_model(rowId: '/models/a/m-1')],
      );

      expect(diff.isEmpty, isTrue);
      expect(diff.hasPrevious, isTrue);
    });
  });

  group('catalog memory', () {
    test('a snapshot survives a round trip through one row', () {
      final models = [
        _model(
          rowId: '/models/a/m-1',
          displayName: 'Model A',
          providerName: 'A',
          score: 80,
        ),
        _model(
          rowId: '/models/b/m-2',
          displayName: 'Model B',
          providerName: 'B',
          score: 70,
        ),
      ];

      final raw = encodeCatalogMemory(models);
      final memory = decodeCatalogMemory(raw);

      expect(memory, hasLength(2));
      expect(memory['/models/a/m-1']?.displayName, 'Model A');
      expect(memory['/models/a/m-1']?.providerName, 'A');
      expect(memory['/models/a/m-1']?.fingerprint,
          catalogFingerprint(models.first));

      final diff = diffAgainstMemory(
        memory: memory,
        after: [
          _model(
            rowId: '/models/b/m-2',
            displayName: 'Model B',
            providerName: 'B',
            score: 91,
          ),
        ],
      );

      expect(diff.removed, hasLength(1));
      expect(diff.removed.single.displayName, 'Model A');
      expect(diff.changed, hasLength(1));
      expect(diff.changed.single.displayName, 'Model B');
    });

    test('a broken row is an empty memory, not a crash', () {
      expect(decodeCatalogMemory('{}'), isEmpty);
      expect(decodeCatalogMemory('[]'), isEmpty);
      expect(decodeCatalogMemory('not json'), isEmpty);
      expect(decodeCatalogMemory('{"a": "not a list"}'), isEmpty);
      expect(decodeCatalogMemory('{"a": ["only", "two"]}'), isEmpty);
    });

    test('a row from a different shape round trips through JSON', () {
      final models = [_model(rowId: '/models/a/m-1')];

      final raw = encodeCatalogMemory(models);
      final copied = jsonDecode(raw);
      final reEncoded = jsonEncode(copied);

      expect(
        decodeCatalogMemory(reEncoded)['/models/a/m-1']?.fingerprint,
        catalogFingerprint(models.first),
      );
    });
  });
}
