import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/providers.dart';

import '../support/sqlite_test_config.dart';

const _detailHtml = '''
<section class="api-details">
  <div class="api-detail">
    <span>Base URL</span>
    <div class="api-detail-value"><code>https://example.com/v1</code></div>
  </div>
  <div class="api-detail">
    <span>Model ID</span>
    <div class="api-detail-value"><code>test/model</code></div>
  </div>
  <div class="api-detail">
    <span>API format</span>
    <strong>OpenAI Chat Completions</strong>
  </div>
</section>
''';

const _url = 'https://freellm.net/models/test/model';
const _detail = ModelDetail(
  modelId: 'test/model',
  baseUrl: 'https://example.com/v1',
  apiFormat: 'OpenAI Chat Completions',
);

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('putModelDetail then getModelDetail round-trips', () async {
    await db.putModelDetail(_url, _detail);

    final cached = await db.getModelDetail(_url);

    expect(cached, isNotNull);
    expect(cached!.modelId, _detail.modelId);
    expect(cached.baseUrl, _detail.baseUrl);
    expect(cached.apiFormat, _detail.apiFormat);
  });

  test('modelDetailProvider returns the cached value without fetching',
      () async {
    await db.putModelDetail(_url, _detail);

    var loaderCalls = 0;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        detailHtmlLoaderProvider.overrideWithValue((_) async {
          loaderCalls++;
          throw StateError('should not fetch');
        }),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(modelDetailProvider(_url).future);

    expect(result.modelId, _detail.modelId);
    expect(loaderCalls, 0);
  });

  test('modelDetailProvider fetches and caches on a miss', () async {
    var loaderCalls = 0;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        detailHtmlLoaderProvider.overrideWithValue((_) async {
          loaderCalls++;
          return _detailHtml;
        }),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(modelDetailProvider(_url).future);

    expect(result.modelId, 'test/model');
    expect(loaderCalls, 1);

    final cached = await db.getModelDetail(_url);
    expect(cached, isNotNull);
    expect(cached!.modelId, 'test/model');
  });
}
