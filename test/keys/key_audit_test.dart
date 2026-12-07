import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/keys/key_audit.dart';

void main() {
  test('a fresh log is empty', () {
    const log = KeyAuditLog();

    expect(log.isEmpty, isTrue);
    expect(log.slugs, isEmpty);
    expect(log.lastUsed('a'), isNull);
    expect(log.latestUse, isNull);
  });

  test('recording a use keeps the slug and the moment', () {
    final at = DateTime.utc(2026, 12, 7, 9, 30);
    final log = const KeyAuditLog().record('openrouter', at);

    expect(log.isEmpty, isFalse);
    expect(log.lastUsed('openrouter'), at);
    expect(log.slugs, <String>['openrouter']);
  });

  test('an older moment never overwrites a newer one', () {
    final newer = DateTime.utc(2026, 12, 7, 12);
    final older = DateTime.utc(2026, 12, 7, 9);

    final log = const KeyAuditLog().record('a', newer).record('a', older);

    // A use recorded late (a background job finishing after the next one
    // started) must not make the log say the key was used in the past.
    expect(log.lastUsed('a'), newer);
  });

  test('the newest use comes first', () {
    final log = const KeyAuditLog()
        .record('a', DateTime.utc(2026, 12, 5))
        .record('b', DateTime.utc(2026, 12, 7))
        .record('c', DateTime.utc(2026, 12, 6));

    expect(log.slugs, <String>['b', 'c', 'a']);
  });

  test('the latest use of the log is the newest moment', () {
    final newest = DateTime.utc(2026, 12, 7, 10);

    final log = const KeyAuditLog()
        .record('a', DateTime.utc(2026, 12, 5))
        .record('b', newest);

    expect(log.latestUse, newest);
  });

  test('forgetting a slug keeps the rest', () {
    final log = const KeyAuditLog()
        .record('a', DateTime.utc(2026, 12, 5))
        .record('b', DateTime.utc(2026, 12, 7));

    final smaller = log.forget('a');

    expect(smaller.lastUsed('a'), isNull);
    expect(smaller.lastUsed('b'), log.lastUsed('b'));
  });

  test('forgetting a slug that was never there changes nothing', () {
    final log = const KeyAuditLog().record('a', DateTime.utc(2026, 12, 5));

    expect(log.forget('b'), log);
  });

  test('clearing forgets every record', () {
    final log =
        const KeyAuditLog().record('a', DateTime.utc(2026, 12, 5)).clear();

    expect(log.isEmpty, isTrue);
  });

  test('the log survives a round trip through one row', () {
    final log = const KeyAuditLog()
        .record('a', DateTime.utc(2026, 12, 5, 9, 30))
        .record('b', DateTime.utc(2026, 12, 7, 10, 15));

    final decoded = decodeKeyAudit(encodeKeyAudit(log));

    expect(decoded, isNotNull);
    expect(decoded!.lastUsed('a'), DateTime.utc(2026, 12, 5, 9, 30));
    expect(decoded.lastUsed('b'), DateTime.utc(2026, 12, 7, 10, 15));
    expect(decoded.slugs, log.slugs);
  });

  test('a damaged row is no log, not a crash', () {
    expect(decodeKeyAudit('not json'), isNull);
    expect(decodeKeyAudit('[]'), isNull);
    expect(decodeKeyAudit('{"a":"not a date"}')?.isEmpty, isTrue);
    expect(decodeKeyAudit('{}')?.isEmpty, isTrue);
  });
}
