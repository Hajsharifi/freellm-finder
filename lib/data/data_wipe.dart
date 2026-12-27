import 'package:drift/drift.dart' show Table, TableInfo;

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

/// What a "delete everything" run found and removed.
class DataWipeReport {
  const DataWipeReport({
    this.keys = 0,
    this.probeRows = 0,
    this.liveModels = 0,
    this.capabilityResults = 0,
    this.usageRows = 0,
    this.models = 0,
    this.providers = 0,
    this.customProviders = 0,
  });

  /// How many keys were deleted.
  final int keys;

  /// How many probe rows were deleted.
  final int probeRows;

  /// How many live-model rows were deleted.
  final int liveModels;

  /// How many capability rows were deleted.
  final int capabilityResults;

  /// How many usage rows were deleted.
  final int usageRows;

  /// How many catalogue model rows were deleted.
  final int models;

  /// How many catalogue provider rows were deleted.
  final int providers;

  /// How many user-defined providers were deleted.
  final int customProviders;

  /// Everything the app holds about the user.
  int get total =>
      keys +
      probeRows +
      liveModels +
      capabilityResults +
      usageRows +
      models +
      providers +
      customProviders;

  /// Whether anything was there to delete at all.
  bool get isEmpty => total == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataWipeReport &&
          runtimeType == other.runtimeType &&
          keys == other.keys &&
          probeRows == other.probeRows &&
          liveModels == other.liveModels &&
          capabilityResults == other.capabilityResults &&
          usageRows == other.usageRows &&
          models == other.models &&
          providers == other.providers &&
          customProviders == other.customProviders;

  @override
  int get hashCode => Object.hash(
        keys,
        probeRows,
        liveModels,
        capabilityResults,
        usageRows,
        models,
        providers,
        customProviders,
      );
}

/// Deletes everything the app stores on the device.
///
/// The button exists because "delete the app" is not enough on its own: the
/// database file survives an uninstall on some Android versions, and a key
/// that outlives the app is a key the user believes they got rid of.
class DataWipeService {
  const DataWipeService({
    required AppDatabase db,
    required KeyStore keys,
  })  : _db = db,
        _keys = keys;

  final AppDatabase _db;
  final KeyStore _keys;

  /// Counts what a wipe would remove, for the preview before it runs.
  Future<DataWipeReport> preview() async {
    return DataWipeReport(
      keys: (await _keys.savedProviderSlugs()).length,
      probeRows: await _count(_db.probes),
      liveModels: await _count(_db.liveModels),
      capabilityResults: await _count(_db.capabilityResults),
      usageRows: await _count(_db.usageSamples),
      models: await _count(_db.models),
      providers: await _count(_db.providers),
      customProviders: await _count(_db.customProviders),
    );
  }

  /// Deletes every row of every table and every stored key.
  ///
  /// The keys are deleted first: a failure in the middle cannot leave a key
  /// behind while the data it belongs to is already gone.
  Future<DataWipeReport> run() async {
    final before = await preview();

    for (final slug in before.keys > 0
        ? (await _keys.savedProviderSlugs()).toList()
        : const <String>[]) {
      await _keys.delete(slug);
    }

    await _db.transaction(() async {
      await _db.delete(_db.probes).go();
      await _db.delete(_db.liveModels).go();
      await _db.delete(_db.capabilityResults).go();
      await _db.delete(_db.usageSamples).go();
      await _db.delete(_db.liveProbeHistory).go();
      await _db.delete(_db.qualityScores).go();
      await _db.delete(_db.models).go();
      await _db.delete(_db.providers).go();
      await _db.delete(_db.customProviders).go();
    });

    return before;
  }

  Future<int> _count(
    TableInfo<Table, dynamic> table,
  ) async {
    final rows = await _db.select(table).get();
    return rows.length;
  }
}

/// Reads a wipe as the summary the confirmation dialog shows.
String describeWipe(DataWipeReport report) {
  if (report.isEmpty) return 'nothing';
  final parts = <String>[];
  if (report.keys > 0) parts.add('${report.keys} keys');
  if (report.probeRows > 0) parts.add('${report.probeRows} probes');
  if (report.liveModels > 0) parts.add('${report.liveModels} live models');
  if (report.capabilityResults > 0) {
    parts.add('${report.capabilityResults} capability results');
  }
  if (report.usageRows > 0) parts.add('${report.usageRows} usage rows');
  if (report.models > 0) parts.add('${report.models} models');
  if (report.providers > 0) parts.add('${report.providers} providers');
  if (report.customProviders > 0) {
    parts.add('${report.customProviders} custom providers');
  }
  return parts.join(', ');
}
