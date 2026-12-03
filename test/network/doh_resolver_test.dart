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

  test('falls back to the next endpoint when the first fails', () async {
    var calls = 0;
    final fake = FakeHttpClientAdapter((options, body) async {
      calls++;
      if (calls == 1) {
        return jsonResponse(<String, dynamic>{'Status': 2}, 200);
      }
      return jsonResponse(<String, dynamic>{
        'Status': 0,
        'Answer': <dynamic>[
          <String, dynamic>{'type': 1, 'data': '5.6.7.8'},
        ],
      }, 200);
    });
    final resolver = DohResolver(dio: dioWith(fake));

    final ip = await resolver.resolve('api.groq.com');

    expect(ip, '5.6.7.8');
    expect(calls, 2);
    expect(resolver.lastEndpoint, DohResolver.defaultEndpoints[1]);
  });

  test('returns null when DoH has no answer', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'Status': 2}, 200),
    );
    final resolver = DohResolver(dio: dioWith(fake));

    expect(await resolver.resolve('api.groq.com'), isNull);
  });

  test('records why resolution failed for diagnostics', () async {
    final fake = FakeHttpClientAdapter(
      (options, body) async =>
          jsonResponse(<String, dynamic>{'Status': 2}, 200),
    );
    final resolver = DohResolver(dio: dioWith(fake));

    expect(await resolver.resolve('api.groq.com'), isNull);
    expect(resolver.lastError, contains('status: 2'));
  });
}
