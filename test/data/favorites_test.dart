import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/providers.dart';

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

  test('toggleFavorite adds then removes a row', () async {
    await db.toggleFavorite('/models/a/1');

    var rows = await db.select(db.favorites).get();
    expect(rows.map((row) => row.rowId), contains('/models/a/1'));

    await db.toggleFavorite('/models/a/1');

    rows = await db.select(db.favorites).get();
    expect(rows, isEmpty);
  });

  test('favoritesProvider emits the starred row IDs', () async {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await db.toggleFavorite('/models/a/1');

    final ids = await container.read(favoritesProvider.future);

    expect(ids, contains('/models/a/1'));
  });
}
