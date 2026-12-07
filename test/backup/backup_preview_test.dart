import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/backup/backup_preview.dart';

void main() {
  group('a history backup', () {
    test('its probes and custom providers are counted', () {
      final preview = describeBackup('''
{
  "version": 1,
  "exportedAt": "2026-12-01T10:00:00.000Z",
  "probes": [1, 2, 3],
  "customProviders": [1]
}
''');

      expect(preview.readable, isTrue);
      expect(preview.probes, 3);
      expect(preview.customProviders, 1);
      expect(preview.isKeyDump, isFalse);
      expect(preview.isEmpty, isFalse);
    });

    test('the summary says the file has no key', () {
      final preview = describeBackup(
        '{"version":1,"exportedAt":null,"probes":[1,2],"customProviders":[]}',
      );

      expect(preview.hasNoKeys, isTrue);
      expect(preview.summary, contains('بدون کلید'));
      expect(preview.summary, contains('2 تست'));
    });

    test('the date the file says it was written is kept', () {
      final preview = describeBackup(
        '{"version":1,"exportedAt":"2026-12-01T10:00:00.000Z",'
        '"probes":[],"customProviders":[]}',
      );

      expect(preview.exportedAt, DateTime.parse('2026-12-01T10:00:00.000Z'));
    });

    test('an empty backup is empty but still readable', () {
      final preview =
          describeBackup('{"version":1,"probes":[],"customProviders":[]}');

      expect(preview.isEmpty, isTrue);
      expect(preview.readable, isTrue);
    });
  });

  group('a key dump', () {
    test('it is told apart from a backup', () {
      final preview = describeBackup('{"openrouter":"sk-a","gemini":"sk-b"}');

      expect(preview.isKeyDump, isTrue);
      expect(preview.keys, 2);
      expect(preview.hasNoKeys, isFalse);
      expect(preview.summary, contains('خروجی کلید'));
      expect(preview.summary, contains('2 کلید'));
    });

    test('an empty dump is empty', () {
      final preview = describeBackup('{}');

      expect(preview.isKeyDump, isTrue);
      expect(preview.keys, 0);
      expect(preview.isEmpty, isTrue);
    });
  });

  group('a file this app cannot read', () {
    test('broken JSON is refused, not half-read', () {
      final preview = describeBackup('not json at all');

      expect(preview.readable, isFalse);
      expect(preview.summary, 'فایل خوانده نمی‌شود');
    });

    test('a JSON list is refused', () {
      expect(describeBackup('[1,2,3]').readable, isFalse);
    });

    test('a map of objects without a version is refused', () {
      expect(describeBackup('{"a":{"b":1}}').readable, isFalse);
    });

    test('a string is refused', () {
      expect(describeBackup('"a string"').readable, isFalse);
    });
  });

  test('the unreadable preview has no counts to show', () {
    const preview = BackupPreview.unreadable();

    expect(preview.probes, 0);
    expect(preview.isKeyDump, isFalse);
    expect(preview.isEmpty, isTrue);
  });
}
