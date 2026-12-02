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
    expect(snapshot.models.length, equals(294));
    expect(snapshot.providers.length, equals(23));
    expect(snapshot.sourceUpdatedAt, isNotNull);
  });

  test('refresh falls back to the bundled asset when all fetches fail',
      () async {
    final repository = repositoryWith(
      MockClient((_) async => http.Response('boom', 500)),
    );

    final snapshot = await repository.refresh();

    expect(snapshot.isStale, isTrue);
    expect(snapshot.staleReason, isNotNull);
    expect(snapshot.models, isNotEmpty);
    expect(snapshot.providers, isNotEmpty);
    expect(snapshot.models.length, equals(294));
    expect(snapshot.providers.length, equals(23));
  });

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

  test('Meta stores sourceUpdatedAt after a successful refresh', () async {
    final repository = repositoryWith(successClient());

    final before = DateTime.now().toUtc();
    await repository.refresh();

    final rows = await db.select(db.meta).get();
    final row = rows.firstWhere((entry) => entry.key == 'sourceUpdatedAt');
    final stored = DateTime.parse(row.value).toUtc();

    expect(
        stored.isBefore(before.subtract(const Duration(seconds: 1))), isFalse);
    expect(
        stored.isAfter(DateTime.now().toUtc().add(const Duration(minutes: 1))),
        isFalse);
  });

  test('watch emits a snapshot after refresh', () async {
    final repository = repositoryWith(successClient());

    final emitted = repository
        .watch()
        .firstWhere((snapshot) => snapshot.models.isNotEmpty)
        .timeout(const Duration(seconds: 5));

    await repository.refresh();
    final snapshot = await emitted;

    expect(snapshot.models.length, equals(294));
    expect(snapshot.providers.length, equals(23));
    expect(snapshot.isStale, isFalse);
  });
}

http.Response _utf8Response(String body) {
  return http.Response.bytes(
    utf8.encode(body),
    200,
    headers: const {'content-type': 'text/html; charset=utf-8'},
  );
}
