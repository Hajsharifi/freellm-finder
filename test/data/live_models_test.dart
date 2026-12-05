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

  test('duplicate live model rows do not abort the replacement', () async {
    await db.replaceLiveModels(<LiveModelsCompanion>[
      LiveModelsCompanion.insert(
        providerSlug: 'custom-ollama',
        modelId: 'llama3.2',
        ok: true,
        latencyMs: 42,
        probedAt: DateTime.utc(2026, 12, 5),
        codingRank: 70,
        rankSource: 'family',
      ),
      LiveModelsCompanion.insert(
        providerSlug: 'custom-ollama',
        modelId: 'llama3.2',
        ok: true,
        latencyMs: 43,
        probedAt: DateTime.utc(2026, 12, 5),
        codingRank: 70,
        rankSource: 'family',
      ),
    ]);

    final rows = await db.select(db.liveModels).get();
    expect(rows, hasLength(1));
  });
}
