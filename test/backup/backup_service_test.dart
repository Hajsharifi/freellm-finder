import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

import '../support/sqlite_test_config.dart';

class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyStore keys;
  late BackupService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = KeyStore(storage: _MemoryStorage());
    service = BackupService(db: db, keys: keys);
  });

  tearDown(() async {
    await db.close();
  });

  test('export/import round-trips probes and keys', () async {
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: '/models/a/1',
            ok: true,
            message: 'ok',
            latencyMs: 120,
            probedAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await keys.save('openrouter', 'sk-test-123');

    final json = await service.export(includeKeys: true);
    expect(json, contains('/models/a/1'));
    expect(json, contains('sk-test-123'));

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final keys2 = KeyStore(storage: _MemoryStorage());
    final service2 = BackupService(db: db2, keys: keys2);

    final count = await service2.import(json);

    expect(count, 1);
    final probes = await db2.select(db2.probes).get();
    expect(probes.single.rowId, '/models/a/1');
    expect(await keys2.read('openrouter'), 'sk-test-123');
  });

  test('export without keys omits the keys section', () async {
    await keys.save('openrouter', 'sk-test-123');

    final json = await service.export(includeKeys: false);

    expect(json, isNot(contains('sk-test-123')));
    expect(json, isNot(contains('"keys"')));
  });
}
