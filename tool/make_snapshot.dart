import 'dart:convert';
import 'dart:io';

import 'package:freellm_finder/data/catalog_snapshot_codec.dart';
import 'package:freellm_finder/data/sources/freellm_html_source.dart';
import 'package:freellm_finder/data/sources/status_json_source.dart';

/// Regenerates `assets/catalog_snapshot.json` from the checked-in fixtures.
///
/// Usage: `dart run tool/make_snapshot.dart`
void main() {
  final statusBody = File('test/fixtures/status.json').readAsStringSync();
  final htmlBody = File('test/fixtures/freellm_models.html').readAsStringSync();

  final providers = StatusJsonSource.parse(statusBody);
  final models = FreellmHtmlSource.parse(htmlBody);

  final statusJson = jsonDecode(statusBody) as Map<String, dynamic>;
  final updatedAt = _parseUpdatedAt(statusJson) ?? DateTime.now().toUtc();

  final encoded = CatalogSnapshotCodec.encode(
    CatalogSnapshotData(
      providers: providers,
      models: models,
      sourceUpdatedAt: updatedAt,
    ),
  );

  final output = File('assets/catalog_snapshot.json');
  output.parent.createSync(recursive: true);
  output.writeAsStringSync('$encoded\n');

  stdout.writeln(
    'Wrote ${output.path}: ${providers.length} providers, '
    '${models.length} models (sourceUpdatedAt: ${updatedAt.toIso8601String()})',
  );
}

DateTime? _parseUpdatedAt(Map<String, dynamic> statusJson) {
  for (final key in const ['catalog_updated_at', 'generated_at']) {
    final raw = statusJson[key];
    if (raw is String && raw.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed.toUtc();
    }
  }
  return null;
}
