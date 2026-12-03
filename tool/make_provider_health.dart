import 'dart:convert';
import 'dart:io';

/// Builds `assets/provider_health.json` from the free llmlatency.dev JSON API.
///
/// Run with: `dart run tool/make_provider_health.dart`
/// Data: https://llmlatency.dev — CC BY 4.0.
Future<void> main() async {
  final client = HttpClient()
    ..badCertificateCallback = (_, __, ___) => true;

  try {
    final rankings = await _getJson(
      client,
      'https://llmlatency.dev/api/rankings.json',
    );
    final incidents = await _getJson(
      client,
      'https://llmlatency.dev/api/incidents.json',
    );

    final regions = <String, dynamic>{};
    final providers = <String, dynamic>{};

    final rawRegions = rankings['regions'] as Map<String, dynamic>;
    for (final regionEntry in rawRegions.entries) {
      final regionId = regionEntry.key;
      final region = regionEntry.value as Map<String, dynamic>;
      regions[regionId] = region['label'];
      for (final row in (region['network'] as List<dynamic>)) {
        final data = row as Map<String, dynamic>;
        final slug = data['provider'] as String;
        final provider = providers.putIfAbsent(
          slug,
          () => <String, dynamic>{'regions': <String, dynamic>{}},
        ) as Map<String, dynamic>;
        (provider['regions'] as Map<String, dynamic>)[regionId] = {
          'p50': data['p50_ms'],
          'p95': data['p95_ms'],
          'uptime': data['uptime_pct'],
        };
      }
    }

    for (final raw in (incidents['incidents'] as List<dynamic>)) {
      final incident = raw as Map<String, dynamic>;
      if (incident['provider_side'] != true) continue;
      final slug = incident['provider'] as String;
      final provider = providers.putIfAbsent(
        slug,
        () => <String, dynamic>{'regions': <String, dynamic>{}},
      ) as Map<String, dynamic>;
      final outages = provider.putIfAbsent('outages', () => <dynamic>[])
          as List<dynamic>;
      outages.add(<String, dynamic>{
        'started': incident['started'],
        'minutes': incident['duration_minutes_observed'],
        'errors': incident['errors'],
      });
    }

    final output = <String, dynamic>{
      'updated': rankings['generated'],
      'source': 'https://llmlatency.dev',
      'license': 'CC-BY-4.0',
      'regions': regions,
      'providers': providers,
    };

    File('assets/provider_health.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(output),
    );
    stdout.writeln(
      'wrote ${providers.length} providers, '
      '${(regions).length} regions, '
      '${(incidents['incidents'] as List<dynamic>).length} incidents',
    );
  } finally {
    client.close();
  }
}

Future<Map<String, dynamic>> _getJson(HttpClient client, String url) async {
  final request = await client.getUrl(Uri.parse(url));
  final response = await request.close();
  if (response.statusCode != 200) {
    throw HttpException('HTTP ${response.statusCode} from $url');
  }
  final body = await response.transform(utf8.decoder).join();
  return jsonDecode(body) as Map<String, dynamic>;
}
