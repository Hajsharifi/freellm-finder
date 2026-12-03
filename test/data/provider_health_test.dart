import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/provider_health.dart';

void main() {
  test('parses regions, measurements and confirmed outages', () {
    final snapshot = ProviderHealthSnapshot.parse('''
    {
      "updated": "2026-12-03T18:46:50Z",
      "regions": {"eu-hetzner": "Europe (Germany)"},
      "providers": {
        "groq": {
          "regions": {
            "eu-hetzner": {"p50": 210, "p95": 299, "uptime": 100}
          },
          "outages": [
            {
              "started": "2026-12-03T17:59:46Z",
              "minutes": 12.8,
              "errors": ["http 503"]
            }
          ]
        }
      }
    }
    ''');

    expect(snapshot.updated, isNotNull);
    final health = snapshot.forProvider('groq');
    expect(health, isNotNull);
    expect(health!.preferred!.p50Ms, 210);
    expect(health.preferred!.uptimePct, 100);
    expect(health.hasOutage, isTrue);
    expect(health.outages.single.errors, <String>['http 503']);
  });

  test('maps catalog slugs onto llmlatency slugs', () {
    final snapshot = ProviderHealthSnapshot.parse('''
    {
      "providers": {
        "google": {
          "regions": {"eu-hetzner": {"p50": 83, "p95": 104, "uptime": 100}}
        },
        "glm": {
          "regions": {"eu-hetzner": {"p50": 188, "p95": 208, "uptime": 99.9}}
        }
      }
    }
    ''');

    expect(snapshot.forProvider('google-gemini')!.preferred!.p50Ms, 83);
    expect(snapshot.forProvider('z-ai-zhipu-ai')!.preferred!.p50Ms, 188);
    expect(snapshot.forProvider('nvidia-nim'), isNull);
  });

  test('malformed input yields an empty snapshot', () {
    final snapshot = ProviderHealthSnapshot.parse('not json');

    expect(snapshot.providers, isEmpty);
    expect(snapshot.regions, isEmpty);
    expect(snapshot.updated, isNull);
  });

  test('bundled provider health asset loads', () async {
    final body = await File('assets/provider_health.json').readAsString();
    final snapshot = ProviderHealthSnapshot.parse(body);

    expect(snapshot.providers.length, greaterThan(20));
    expect(snapshot.forProvider('groq'), isNotNull);
    expect(snapshot.forProvider('google-gemini'), isNotNull);
    expect(snapshot.regions.keys, contains('eu-hetzner'));
    expect(snapshot.updated, isNotNull);
  });
}
