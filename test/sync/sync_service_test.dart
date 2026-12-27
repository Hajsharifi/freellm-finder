import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/sync/sync_service.dart';

void main() {
  group('mergeKeys', () {
    test('keeps keys present on only one side (no deletions)', () {
      final merged = mergeKeys({'a': 'local-a'}, {}, {'b': 'remote-b'}, {});
      expect(merged, {'a': 'local-a', 'b': 'remote-b'});
    });

    test('newest timestamp wins on conflict', () {
      expect(
        mergeKeys({'a': 'old'}, {'a': 100}, {'a': 'new'}, {'a': 200})['a'],
        'new',
      );
      expect(
        mergeKeys({'a': 'new'}, {'a': 300}, {'a': 'old'}, {'a': 200})['a'],
        'new',
      );
    });

    test('identical keys stay', () {
      expect(mergeKeys({'a': 'x'}, {}, {'a': 'x'}, {}), {'a': 'x'});
    });
  });
}
