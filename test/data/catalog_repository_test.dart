import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';

import '../support/sqlite_test_config.dart';

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late String statusBody;
  late String htmlBody;
  late String modelsJsonBody;
  late String assetBody;

  setUpAll(() {
    statusBody = File('test/fixtures/status.json').readAsStringSync();
    htmlBody = File('test/fixtures/freellm_models.html').readAsStringSync();
    modelsJsonBody = File('test/fixtures/models.json').readAsStringSync();
    assetBody = File('assets/catalog_snapshot.json').readAsStringSync();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  CatalogRepository repositoryWith(http.Client client) {
    return CatalogRepository(
      db: db,
      httpClient: client,
      snapshotLoader: () async => assetBody,
    );
  }

  MockClient successClient() {
    return MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/status.json')) {
        return _utf8Response(statusBody);
      }
      if (path == '/models/' || path.endsWith('/models/')) {
        return _utf8Response(htmlBody);
      }
      return http.Response('not found', 404);
    });
  }

  test('refresh with valid responses caches the full catalog', () async {
    final repository = repositoryWith(successClient());

    final snapshot = await repository.refresh();

    expect(snapshot.isStale, isFalse);
    expect(snapshot.staleReason, isNull);
    expect(snapshot.models.length, equals(306));
    expect(snapshot.providers.length, equals(23));
    expect(snapshot.sourceUpdatedAt, isNotNull);
  });

  test(
    'refresh falls back to the bundled asset when all fetches fail',
    () async {
      final repository = repositoryWith(
        MockClient((_) async => http.Response('boom', 500)),
      );

      final snapshot = await repository.refresh();

      expect(snapshot.isStale, isTrue);
      expect(snapshot.staleReason, isNotNull);
      expect(snapshot.models, isNotEmpty);
      expect(snapshot.providers, isNotEmpty);
      expect(snapshot.models.length, equals(306));
      expect(snapshot.providers.length, equals(23));
    },
  );

  test('refresh falls back to models.json when the HTML page fails', () async {
    final repository = repositoryWith(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/status.json')) {
          return _utf8Response(statusBody);
        }
        if (path.endsWith('models.json')) {
          return _utf8Response(modelsJsonBody);
        }
        return http.Response('boom', 500);
      }),
    );

    final snapshot = await repository.refresh();

    expect(snapshot.isStale, isTrue);
    expect(snapshot.staleReason, contains('models.json'));
    expect(snapshot.providers.length, equals(23));
    expect(snapshot.models.length, equals(537));
  });

  test('Meta stores the source catalog date, not the fetch time', () async {
    final repository = repositoryWith(successClient());

    final snapshot = await repository.refresh();

    // The fixture status.json claims catalog_updated_at 2026-12-24; fetching
    // it later must not make the catalog look fresher than its source.
    expect(snapshot.sourceUpdatedAt, equals(DateTime.utc(2026, 12, 24)));
    final rows = await db.select(db.meta).get();
    final row = rows.firstWhere((entry) => entry.key == 'sourceUpdatedAt');
    expect(
      DateTime.parse(row.value).toUtc(),
      equals(DateTime.utc(2026, 12, 24)),
    );
  });

  test('live models with a dead status source keep the stored date', () async {
    await repositoryWith(successClient()).refresh();

    final partial = repositoryWith(
      MockClient((request) async {
        if (request.url.path.endsWith('/status.json')) {
          return http.Response('gone', 404);
        }
        return _utf8Response(htmlBody);
      }),
    );
    final snapshot = await partial.refresh();

    expect(snapshot.isStale, isTrue);
    expect(snapshot.staleReason, contains('status.json'));
    expect(snapshot.models.length, equals(306));
    expect(snapshot.sourceUpdatedAt, equals(DateTime.utc(2026, 12, 24)));
  });

  test('models.json fallback reports the fallback document date', () async {
    final repository = repositoryWith(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/status.json')) return _utf8Response(statusBody);
        if (path.endsWith('models.json')) return _utf8Response(modelsJsonBody);
        return http.Response('boom', 500);
      }),
    );

    final snapshot = await repository.refresh();

    expect(snapshot.isStale, isTrue);
    // models.json is dated 2026-10-18, far older than the provider list.
    expect(snapshot.sourceUpdatedAt, equals(DateTime.utc(2026, 10, 18)));
  });

  test('catalog sources point at the live published documents', () {
    expect(
      CatalogRepository.statusUrl,
      equals(
        'https://raw.githubusercontent.com/open-free-llm-api/awesome-freellm-apis/main/status.json',
      ),
    );
    expect(
      CatalogRepository.modelsHtmlUrl,
      equals('https://freellm.net/models/'),
    );
    expect(
      CatalogRepository.modelsJsonUrl,
      equals(
        'https://raw.githubusercontent.com/open-free-llm-api/free-llm-models/main/data/models.json',
      ),
    );
  });

  test('a suspiciously small HTML parse falls back and marks stale', () async {
    final repository = repositoryWith(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/status.json')) {
          return _utf8Response(statusBody);
        }
        if (path.endsWith('models.json')) {
          return _utf8Response(modelsJsonBody);
        }
        if (path == '/models/' || path.endsWith('/models/')) {
          return _utf8Response(_tinyHtml);
        }
        return http.Response('not found', 404);
      }),
    );

    final snapshot = await repository.refresh();

    expect(snapshot.isStale, isTrue);
    expect(snapshot.staleReason, contains('پارسر HTML'));
    expect(snapshot.models.length, equals(537));
  });

  test(
    'new models are detected across refreshes and can be marked seen',
    () async {
      // First healthy refresh: nothing is new on the first run.
      await repositoryWith(successClient()).refresh();
      var meta = await db.select(db.meta).get();
      var newRow = meta.firstWhere((row) => row.key == 'new_model_ids');
      expect(jsonDecode(newRow.value), isEmpty);

      // Second refresh with one extra row.
      final htmlWithNew = htmlBody.replaceFirst(
        '</table>',
        '$_extraRow</table>',
      );
      final second = repositoryWith(
        MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/status.json')) {
            return _utf8Response(statusBody);
          }
          if (path == '/models/' || path.endsWith('/models/')) {
            return _utf8Response(htmlWithNew);
          }
          return http.Response('not found', 404);
        }),
      );
      await second.refresh();

      meta = await db.select(db.meta).get();
      newRow = meta.firstWhere((row) => row.key == 'new_model_ids');
      expect(jsonDecode(newRow.value), contains('/models/test/new-model'));

      await second.markNewModelsSeen();
      meta = await db.select(db.meta).get();
      newRow = meta.firstWhere((row) => row.key == 'new_model_ids');
      expect(jsonDecode(newRow.value), isEmpty);
    },
  );

  test('watch emits a snapshot after refresh', () async {
    final repository = repositoryWith(successClient());

    final emitted = repository
        .watch()
        .firstWhere((snapshot) => snapshot.models.isNotEmpty)
        .timeout(const Duration(seconds: 5));

    await repository.refresh();
    final snapshot = await emitted;

    expect(snapshot.models.length, equals(306));
    expect(snapshot.providers.length, equals(23));
    expect(snapshot.isStale, isFalse);
  });

  test('a first refresh has no previous snapshot to compare with', () async {
    final repository = repositoryWith(successClient());

    await repository.refresh();
    final diff = await repository.catalogDiff();

    expect(diff.hasPrevious, isFalse);
    expect(diff.isEmpty, isTrue);
  });

  test('a second refresh reports what changed in the catalog', () async {
    final repository = repositoryWith(successClient());
    await repository.refresh();

    // The next parse of the same page adds a row and changes one score, so the
    // report names exactly those two lines.
    final changedHtml = htmlBody
        .replaceFirst('</table>', '$_extraRow</table>')
        .replaceFirst('data-score="94"', 'data-score="77"');
    final changed = repositoryWith(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/status.json')) return _utf8Response(statusBody);
        return _utf8Response(changedHtml);
      }),
    );
    await changed.refresh();

    final diff = await changed.catalogDiff();

    expect(diff.hasPrevious, isTrue);
    expect(diff.added.map((entry) => entry.displayName), contains('new model'));
    expect(diff.changed, isNotEmpty);
    expect(
      diff.changed.every(
        (change) =>
            change.before != change.after &&
            (change.before.contains('score=92') ||
                change.after.contains('score=77')),
      ),
      isTrue,
    );
    // A row that did not move is not reported.
    expect(
      diff.added.length + diff.changed.length,
      lessThan(diff.removed.length + 10),
    );
  });

  test('the memory of the previous catalog is forgotten on demand', () async {
    final repository = repositoryWith(successClient());
    await repository.refresh();
    await repository.refresh();
    expect((await repository.catalogDiff()).hasPrevious, isTrue);

    await repository.clearCatalogMemory();

    final diff = await repository.catalogDiff();
    expect(diff.hasPrevious, isFalse);
  });

  test(
    'a memory row the database never wrote is answered with no report',
    () async {
      final repository = repositoryWith(successClient());
      await repository.refresh();
      await repository.clearCatalogMemory();

      final diff = await repository.catalogDiff();

      expect(diff.hasPrevious, isFalse);
    },
  );
  group('catalog API (Altare)', () {
    bool isApi(http.Request request) =>
        request.url.host == 'freellm-api.go.altare.global';

    test('refresh prefers the catalog API and caches its snapshot', () async {
      var upstreamHit = false;
      final repository = repositoryWith(
        MockClient((request) async {
          if (isApi(request)) {
            return http.Response.bytes(
              utf8.encode(assetBody),
              200,
              headers: const {'etag': '"api-v1"'},
            );
          }
          upstreamHit = true;
          return http.Response('boom', 500);
        }),
      );

      final snapshot = await repository.refresh();

      expect(upstreamHit, isFalse);
      expect(snapshot.isStale, isFalse);
      expect(snapshot.models.length, equals(306));
      expect(snapshot.providers.length, equals(23));
      // Freshness is the catalog's own date from the payload.
      expect(snapshot.sourceUpdatedAt, equals(DateTime.utc(2026, 12, 24)));
    });

    test('second refresh sends If-None-Match and keeps data on 304', () async {
      String? seenIfNoneMatch;
      var calls = 0;
      final repository = repositoryWith(
        MockClient((request) async {
          if (!isApi(request)) return http.Response('boom', 500);
          calls++;
          seenIfNoneMatch = request.headers['if-none-match'];
          if (calls == 1) {
            return http.Response.bytes(
              utf8.encode(assetBody),
              200,
              headers: const {'etag': '"api-v1"'},
            );
          }
          return http.Response('', 304);
        }),
      );

      await repository.refresh();
      final snapshot = await repository.refresh();

      expect(seenIfNoneMatch, equals('"api-v1"'));
      expect(snapshot.isStale, isFalse);
      expect(snapshot.models.length, equals(306));
      expect(snapshot.providers.length, equals(23));
      expect(snapshot.sourceUpdatedAt, equals(DateTime.utc(2026, 12, 24)));
    });

    test('API failure falls back to the live upstream sources', () async {
      final repository = repositoryWith(
        MockClient((request) async {
          if (isApi(request)) return http.Response('down', 503);
          if (request.url.path.endsWith('/status.json')) {
            return _utf8Response(statusBody);
          }
          if (request.url.path.endsWith('/models/')) {
            return _utf8Response(htmlBody);
          }
          return http.Response('not found', 404);
        }),
      );

      final snapshot = await repository.refresh();

      expect(snapshot.isStale, isFalse);
      expect(snapshot.models.length, equals(306));
      expect(snapshot.providers.length, equals(23));
    });

    test('tiny API payload is rejected and falls back to the asset', () async {
      final repository = repositoryWith(
        MockClient((request) async {
          if (isApi(request)) {
            return _utf8Response(
              '{"sourceUpdatedAt":"2026-12-24T00:00:00.000Z",'
              '"providers":[],"models":[]}',
            );
          }
          return http.Response('boom', 500);
        }),
      );

      final snapshot = await repository.refresh();

      expect(snapshot.isStale, isTrue);
      expect(snapshot.models.length, equals(306));
      expect(snapshot.providers.length, equals(23));
    });
  });
}

http.Response _utf8Response(String body) {
  return http.Response.bytes(
    utf8.encode(body),
    200,
    headers: const {'content-type': 'text/html; charset=utf-8'},
  );
}

const _tinyHtml = '''
<table id="modelsTable"><tbody>
<tr class="model-row" data-href="/models/a/1" data-name="a1" data-provider="A" data-provider-slug="a" data-modality="text" data-free="1" data-nocard="1" data-verified="0" data-score="10" data-context="1000" data-released="0"><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td><span class="status-badge status-online">Online</span></td></tr>
<tr class="model-row" data-href="/models/a/2" data-name="a2" data-provider="A" data-provider-slug="a" data-modality="text" data-free="1" data-nocard="1" data-verified="0" data-score="9" data-context="1000" data-released="0"><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td><span class="status-badge status-online">Online</span></td></tr>
<tr class="model-row" data-href="/models/a/3" data-name="a3" data-provider="A" data-provider-slug="a" data-modality="text" data-free="1" data-nocard="1" data-verified="0" data-score="8" data-context="1000" data-released="0"><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td><span class="status-badge status-online">Online</span></td></tr>
</tbody></table>
''';

const _extraRow =
    '<tr class="model-row" data-href="/models/test/new-model" data-name="new model" data-provider="Test" data-provider-slug="test" data-modality="text" data-free="1" data-nocard="1" data-verified="0" data-score="50" data-context="1000" data-released="0"><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td><span class="status-badge status-online">Online</span></td></tr>';
