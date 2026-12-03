import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/network/doh_resolver.dart';

import '../probe/fake_http_client_adapter.dart';

void main() {
  test('resolves an A record through DoH', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async => jsonResponse(<String, dynamic>{
        'Status': 0,
        'Answer': <dynamic>[
          <String, dynamic>{
            'name': 'api.groq.com.',
            'type': 1,
            'TTL': 300,
            'data': '1.2.3.4',
          },
        ],
      }, 200),
    );
    final resolver = DohResolver(dio: dioWith(fake));

    final ip = await resolver.resolve('api.groq.com');

    expect(ip, '1.2.3.4');
    final request = fake.requests.single;
    expect(request.options.uri.queryParameters['name'], 'api.groq.com');
    expect(request.options.uri.queryParameters['type'], 'A');
    expect(request.options.headers['Accept'], 'application/dns-json');
  });

  test('returns null when DoH has no answer', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'Status': 2}, 200),
    );
    final resolver = DohResolver(dio: dioWith(fake));

    expect(await resolver.resolve('api.groq.com'), isNull);
  });
}
