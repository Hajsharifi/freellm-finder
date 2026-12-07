import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/history_sanitizer.dart';

import '../support/sqlite_test_config.dart';

/// In-memory secure storage for the tests.
class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> values = <String, String>{};

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late _MemoryStorage storage;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = _MemoryStorage();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> addProbe({
    required String rowId,
    required String message,
    String? technicalDetail,
    DateTime? probedAt,
  }) async {
    await db.into(db.probes).insert(
          ProbesCompanion.insert(
            rowId: rowId,
            ok: false,
            message: message,
            latencyMs: 120,
            probedAt: probedAt ?? DateTime.utc(2026, 12, 1),
            stage: const Value('response'),
            technicalDetail: Value(technicalDetail),
          ),
        );
  }

  test('scrubs a raw credential from an old probe row', () async {
    const key = 'sk-live-1234567890abcdefghijklmnopqrstuvwxyz';
    await storage.write('api_key_openrouter', key);
    await addProbe(
      rowId: '/models/openrouter/model-a',
      message: 'invalid key',
      technicalDetail: 'server said: the key $key is not allowed',
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );
    final changed = await sanitizer.sanitize();

    expect(changed, 1);
    final row = (await db.select(db.probes).get()).single;
    expect(row.technicalDetail, isNot(contains(key)));
    expect(row.technicalDetail, contains('***'));
  });

  test('scrubs an opaque credential when no key is stored', () async {
    // A provider can echo a credential the app does not know anymore: the key
    // was deleted after the probe, or the row was written by an older version.
    const opaque = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9tU1vW3xY5z';
    await addProbe(
      rowId: '/models/openrouter/model-b',
      message: 'request failed',
      technicalDetail: 'token $opaque rejected',
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );
    final changed = await sanitizer.sanitize();

    expect(changed, 1);
    final row = (await db.select(db.probes).get()).single;
    expect(row.technicalDetail, isNot(contains(opaque)));
    expect(row.technicalDetail, contains('***'));
  });

  test('scrubs a credential that a provider echoed into the row ID', () async {
    // The row ID is a path the app shows in the history, and a provider that
    // echoes a key into its response can put one there. A row whose ID still
    // holds the key is a row that must be written, even though every other
    // field of it is already clean.
    const key = 'sk-live-1234567890abcdefghijklmnopqrstuvwxyz';
    await storage.write('api_key_openrouter', key);
    await addProbe(
      rowId: '/models/openrouter/model-$key',
      message: 'کلید نامعتبر است',
      technicalDetail: 'HTTP 401',
      probedAt: DateTime.utc(2026, 11, 20),
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );

    // The other fields were already clean, so only the ID row warrants a write.
    expect(await sanitizer.sanitize(), 1);
    final row = (await db.select(db.probes).get()).single;
    expect(row.rowId, isNot(contains(key)));
    expect(row.rowId, contains('model-***'));

    // And the row is not written again on the next run.
    expect(await sanitizer.sanitize(), 0);
  });

  test('leaves a clean row untouched', () async {
    await addProbe(
      rowId: '/models/openrouter/model-c',
      message: 'کلید نامعتبر است',
      technicalDetail: 'HTTP 401',
      probedAt: DateTime.utc(2026, 11, 20),
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );
    final changed = await sanitizer.sanitize();

    expect(changed, 0);
    final row = (await db.select(db.probes).get()).single;
    expect(row.message, 'کلید نامعتبر است');
    expect(row.technicalDetail, 'HTTP 401');
    // Drift stores a timestamp as an epoch and reads it back in local time.
    expect(row.probedAt, DateTime.utc(2026, 11, 20).toLocal());
  });

  test('is a no-op when the sanitizer already ran', () async {
    const key = 'sk-live-1234567890abcdefghijklmnopqrstuvwxyz';
    await storage.write('api_key_openrouter', key);
    await addProbe(
      rowId: '/models/openrouter/model-d',
      message: 'invalid key',
      technicalDetail: 'server said: the key $key is not allowed',
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );

    expect(await sanitizer.sanitize(), 1);
    // The second run must not touch the already-clean row again.
    expect(await sanitizer.sanitize(), 0);
  });

  test('a lower threshold makes the sanitizer run again', () async {
    // The marker remembers that the history was scrubbed. A user who lowers
    // the threshold afterwards wants a longer token to be masked too, so the
    // scrub has to run again.
    const opaque = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9';
    await addProbe(
      rowId: '/models/openrouter/model-g',
      message: 'request failed',
      technicalDetail: 'token $opaque rejected',
    );

    final lenient = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );
    expect(await lenient.sanitize(), 0);

    final strict = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
      minLength: 24,
    );
    expect(await strict.sanitize(), 1);

    final row = (await db.select(db.probes).get()).single;
    expect(row.technicalDetail, isNot(contains(opaque)));
    expect(row.technicalDetail, contains('***'));
  });

  test('a new key makes the sanitizer run again', () async {
    const key = 'sk-live-1234567890abcdefghijklmnopqrstuvwxyz';
    await storage.write('api_key_openrouter', key);
    await addProbe(
      rowId: '/models/openrouter/model-e',
      message: 'invalid key',
      technicalDetail: 'server said: the key $key is not allowed',
    );

    final sanitizer = HistorySanitizer(
      db: db,
      keys: KeyStore(storage: storage),
    );
    expect(await sanitizer.sanitize(), 1);

    // A key that was added after the first run can still be in an old row.
    const laterKey = 'sk-later-9876543210zyxwvutsrqponmlkjihgfedcba';
    await storage.write('api_key_mistral', laterKey);
    await addProbe(
      rowId: '/models/mistral/model-f',
      message: 'invalid key',
      technicalDetail: 'server said: the key $laterKey is not allowed',
    );

    expect(await sanitizer.sanitize(), 1);
    final rows = await db.select(db.probes).get();
    for (final row in rows) {
      expect(row.technicalDetail, isNot(contains(laterKey)));
    }
  });
}
