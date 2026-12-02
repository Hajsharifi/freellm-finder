import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/keys/key_store.dart';

/// In-memory stand-in for the platform secure storage.
class FakeSecureStorage implements SecureStorageAdapter {
  final Map<String, String> values = <String, String>{};

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(values);
}

void main() {
  late FakeSecureStorage storage;
  late KeyStore keyStore;

  setUp(() {
    storage = FakeSecureStorage();
    keyStore = KeyStore(storage: storage);
  });

  test('save then read round-trips the key', () async {
    await keyStore.save('gemini', 'sk-test-secret');

    expect(await keyStore.read('gemini'), 'sk-test-secret');
  });

  test('read returns null for a provider without a key', () async {
    expect(await keyStore.read('missing'), isNull);
  });

  test('save replaces an existing key', () async {
    await keyStore.save('gemini', 'first');
    await keyStore.save('gemini', 'second');

    expect(await keyStore.read('gemini'), 'second');
  });

  test('delete removes the stored key', () async {
    await keyStore.save('gemini', 'sk-test-secret');

    await keyStore.delete('gemini');

    expect(await keyStore.read('gemini'), isNull);
    expect(await keyStore.savedProviderSlugs(), isEmpty);
  });

  test('delete is a no-op for a provider without a key', () async {
    await keyStore.delete('missing');

    expect(await keyStore.savedProviderSlugs(), isEmpty);
  });

  test('savedProviderSlugs lists only providers with keys', () async {
    await keyStore.save('gemini', 'a');
    await keyStore.save('openrouter', 'b');

    expect(
      await keyStore.savedProviderSlugs(),
      equals(<String>{'gemini', 'openrouter'}),
    );
  });

  test('savedProviderSlugs ignores unrelated storage entries', () async {
    await storage.write('unrelated', 'value');
    await keyStore.save('gemini', 'a');

    expect(await keyStore.savedProviderSlugs(), equals(<String>{'gemini'}));
  });

  test('save trims surrounding whitespace', () async {
    await keyStore.save('gemini', '  sk-test-secret  ');

    expect(await keyStore.read('gemini'), 'sk-test-secret');
  });

  test('save rejects an empty key without storing anything', () async {
    expect(
      () => keyStore.save('gemini', '   '),
      throwsA(isA<ArgumentError>()),
    );

    expect(storage.values, isEmpty);
  });

  test('keys are namespaced per provider', () async {
    await keyStore.save('gemini', 'a');
    await keyStore.save('openrouter', 'b');

    expect(storage.values['api_key_gemini'], 'a');
    expect(storage.values['api_key_openrouter'], 'b');
  });
}
