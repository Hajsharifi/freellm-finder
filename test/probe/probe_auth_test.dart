import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/probe/probe_auth.dart';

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
}
