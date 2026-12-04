import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

ProviderInfo _provider({
  bool requiresKey = true,
  String? authHeader,
}) {
  return ProviderInfo(
    slug: 'custom-ollama',
    name: 'Ollama',
    baseUrl: 'http://192.168.1.10:11434/v1',
    status: 'Custom',
    freeModelsCount: 0,
    verifiedProtocols: const <String>[],
    isCustom: true,
    requiresKey: requiresKey,
    authHeader: authHeader,
  );
}

void main() {
  test('bearer auth sends an Authorization header', () {
    final auth = ProbeAuth.bearer('sk-test-123');

    expect(auth.headers, <String, String>{
      'Authorization': 'Bearer sk-test-123',
    });
    expect(auth.apiKey, 'sk-test-123');
    expect(auth.isAnonymous, isFalse);
  });

  test('custom header auth sends the named header', () {
    final auth = ProbeAuth.header('x-api-key', 'sk-test-123');

    expect(auth.headers, <String, String>{'x-api-key': 'sk-test-123'});
    expect(auth.apiKey, 'sk-test-123');
    expect(auth.isAnonymous, isFalse);
  });

  test('anonymous auth sends no header', () {
    const auth = ProbeAuth.none();

    expect(auth.headers, isEmpty);
    expect(auth.apiKey, isEmpty);
    expect(auth.isAnonymous, isTrue);
  });

  test('forProvider returns none when the provider needs no key', () {
    final auth = ProbeAuth.forProvider(_provider(requiresKey: false), 'sk-1');

    expect(auth.isAnonymous, isTrue);
    expect(auth.headers, isEmpty);
  });

  test('forProvider returns none when no key is stored', () {
    final auth = ProbeAuth.forProvider(_provider(), null);

    expect(auth.isAnonymous, isTrue);
  });

  test('forProvider uses the custom header when the provider defines one', () {
    final auth = ProbeAuth.forProvider(
      _provider(authHeader: 'x-api-key'),
      ' sk-test-123 ',
    );

    expect(auth.headers, <String, String>{'x-api-key': 'sk-test-123'});
    expect(auth.apiKey, 'sk-test-123');
  });

  test('forProvider falls back to bearer auth', () {
    final auth = ProbeAuth.forProvider(_provider(), 'sk-test-123');

    expect(auth.headers, <String, String>{
      'Authorization': 'Bearer sk-test-123',
    });
  });
}
