import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';

import '../support/sqlite_test_config.dart';

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('setProviderBaseUrl sets and clears an override', () async {
    await db.setProviderBaseUrl('groq', 'https://proxy.example.com/v1');

    var rows = await db.select(db.providerOverrides).get();
    expect(rows.single.slug, 'groq');
    expect(rows.single.baseUrl, 'https://proxy.example.com/v1');

    await db.setProviderBaseUrl('groq', '');

    rows = await db.select(db.providerOverrides).get();
    expect(rows, isEmpty);
  });
}
