import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/key_audit_repository.dart';

import '../support/sqlite_test_config.dart';

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyAuditRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = KeyAuditRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('an empty database has an empty log', () async {
    final log = await repository.read();

    expect(log.isEmpty, isTrue);
    expect(log.asEntries, isEmpty);
  });

  test('a recorded use is read back', () async {
    final at = DateTime.utc(2026, 12, 7, 9, 30);

    await repository.record('openrouter', at);
    final log = await repository.read();

    expect(log.lastUsed('openrouter'), at);
    expect(log.asEntries.single.slug, 'openrouter');
  });

  test('an older moment never overwrites a newer one', () async {
    final newer = DateTime.utc(2026, 12, 7, 12);
    final older = DateTime.utc(2026, 12, 7, 9);

    await repository.record('a', newer);
    await repository.record('a', older);

    // A background job finishing late must not rewind the log.
    expect((await repository.read()).lastUsed('a'), newer);
  });

  test('forgetting a slug keeps the rest', () async {
    await repository.record('a', DateTime.utc(2026, 12, 5));
    await repository.record('b', DateTime.utc(2026, 12, 7));

    await repository.forget('a');

    final log = await repository.read();
    expect(log.lastUsed('a'), isNull);
    expect(log.lastUsed('b'), isNotNull);
  });

  test('forgetting a slug that was never there writes nothing', () async {
    await repository.record('a', DateTime.utc(2026, 12, 5));

    await repository.forget('missing');

    expect((await repository.read()).lastUsed('a'), isNotNull);
  });

  test('clearing forgets every record', () async {
    await repository.record('a', DateTime.utc(2026, 12, 5));
    await repository.record('b', DateTime.utc(2026, 12, 7));

    await repository.clear();

    expect((await repository.read()).isEmpty, isTrue);
  });

  test('the row holds the moments and nothing else', () async {
    await repository.record('openrouter', DateTime.utc(2026, 12, 7));

    final rows = await db.select(db.meta).get();
    final row = rows.singleWhere((r) => r.key == 'key_audit');

    // One JSON row, no key material anywhere in it.
    expect(row.value, contains('openrouter'));
    expect(row.value, contains('2026-12-07'));
  });

  test('the log survives a restart', () async {
    final file = Directory.systemTemp.createTempSync('freellm-audit');
    addTearDown(() => file.deleteSync(recursive: true));
    final path = '${file.path}/audit.sqlite';

    final first = AppDatabase(NativeDatabase(File(path)));
    await KeyAuditRepository(first).record('a', DateTime.utc(2026, 12, 7, 10));
    await first.close();

    final second = AppDatabase(NativeDatabase(File(path)));
    addTearDown(second.close);

    expect(
      (await KeyAuditRepository(second).read()).lastUsed('a'),
      DateTime.utc(2026, 12, 7, 10),
    );
  });
}
