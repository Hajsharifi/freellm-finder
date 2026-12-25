import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/backup/encrypted_backup.dart';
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureSqliteForTests);

  group('EncryptedBackup', () {
    test('round-trips and hides the plain text', () async {
      final envelope =
          await EncryptedBackup.encrypt('{"k":"sk-secret"}', 'correct horse');

      expect(EncryptedBackup.isEncryptedBackup(envelope), isTrue);
      expect(envelope, isNot(contains('sk-secret')));
      expect(
        await EncryptedBackup.decrypt(envelope, 'correct horse'),
        equals('{"k":"sk-secret"}'),
      );
    });

    test('a wrong passphrase is refused', () async {
      final envelope = await EncryptedBackup.encrypt('{}', 'correct horse');

      expect(
        () => EncryptedBackup.decrypt(envelope, 'wrong passphrase'),
        throwsFormatException,
      );
    });

    test('a short passphrase is refused', () async {
      expect(
        () => EncryptedBackup.encrypt('{}', 'short'),
        throwsFormatException,
      );
    });

    test('plain backups are not mistaken for encrypted ones', () {
      expect(EncryptedBackup.isEncryptedBackup('{"version":1}'), isFalse);
      expect(EncryptedBackup.isEncryptedBackup('not json'), isFalse);
    });
  });

  group('BackupService encrypted export', () {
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

    test('every key is restored on another device', () async {
      await keys.save('openrouter', 'sk-or-123456');
      await keys.save('groq', 'gsk-abcdef');

      final envelope = await service.exportEncrypted('my passphrase');
      expect(envelope, isNot(contains('sk-or-123456')));
      expect(envelope, isNot(contains('gsk-abcdef')));

      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      final keys2 = KeyStore(storage: _MemoryStorage());
      final service2 = BackupService(db: db2, keys: keys2);

      final result =
          await service2.importEncrypted(envelope, 'my passphrase');

      expect(result.skippedProviderSlugs, isEmpty);
      expect(await keys2.read('openrouter'), equals('sk-or-123456'));
      expect(await keys2.read('groq'), equals('gsk-abcdef'));
    });

    test('the plain backup still carries no key', () async {
      await keys.save('openrouter', 'sk-or-123456');

      final json = await service.export();

      expect(json, isNot(contains('sk-or-123456')));
      expect(json, isNot(contains('"keys"')));
    });
  });
}
