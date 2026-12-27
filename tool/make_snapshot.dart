import 'dart:io';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/catalog_snapshot_codec.dart';
import 'package:freellm_finder/data/sources/freellm_html_source.dart';
import 'package:freellm_finder/data/sources/status_json_source.dart';

/// Regenerates `assets/catalog_snapshot.json` from the checked-in fixtures.
///
/// Usage: `dart run tool/make_snapshot.dart`
void main() {
  final statusBody = File('test/fixtures/status.json').readAsStringSync();
  final htmlBody = File('test/fixtures/freellm_models.html').readAsStringSync();

  final providers = StatusJsonSource.parse(statusBody)
      .where((p) => !CatalogRepository.excludedProviderSlugs.contains(p.slug))
      .toList();
  final models = FreellmHtmlSource.parse(htmlBody)
      .where(
        (m) =>
            !CatalogRepository.excludedProviderSlugs.contains(m.providerSlug),
      )
      .toList();

  final updatedAt =
      StatusJsonSource.parseUpdatedAt(statusBody) ?? DateTime.now().toUtc();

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
