import 'dart:convert';
import 'dart:io';

import 'package:freellm_finder/data/sources/model_detail_source.dart';

/// Scrapes every freellm.net model detail page and writes the connection
/// details to `assets/model_details.json`.
///
/// Run with: `dart run tool/make_model_details.dart`
Future<void> main() async {
  final snapshot = jsonDecode(
    File('assets/catalog_snapshot.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final models = (snapshot['models'] as List<dynamic>).cast<Map<String, dynamic>>();

  final client = HttpClient()
    ..badCertificateCallback = (_, __, ___) => true;

  final details = <String, dynamic>{};
  var done = 0;

  for (final model in models) {
    final detailPath = model['detailPath'] as String? ?? '';
    if (detailPath.isEmpty) continue;
    final url = 'https://freellm.net$detailPath';
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) {
        stderr.writeln('skip $url (${response.statusCode})');
        continue;
      }
      final html = await response.transform(utf8.decoder).join();
      final detail = ModelDetailSource.parse(html);
      details[detailPath] = <String, dynamic>{
        'modelId': detail.modelId,
        'baseUrl': detail.baseUrl,
        'apiFormat': detail.apiFormat,
      };
    } catch (error) {
      stderr.writeln('fail $url: $error');
    }

    done++;
    if (done % 25 == 0) {
      stdout.writeln('$done/${models.length}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  client.close();

  File('assets/model_details.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'updated': DateTime.now().toUtc().toIso8601String(),
      'details': details,
    }),
  );
  stdout.writeln('wrote ${details.length} details');
}
