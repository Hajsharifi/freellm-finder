import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Cached provider catalog entries from `status.json`.
class Providers extends Table {
  TextColumn get slug => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text().nullable()();
  TextColumn get apiKeyUrl => text().nullable()();
  TextColumn get status => text()();
  IntColumn get freeModelsCount => integer()();
  TextColumn get verifiedProtocols => text()();

  @override
  Set<Column> get primaryKey => {slug};
}

/// Cached free model rows from the freellm.net models table.
@DataClassName('ModelRow')
class Models extends Table {
  TextColumn get rowId => text()();
  TextColumn get providerSlug => text()();
  TextColumn get providerName => text()();
  TextColumn get displayName => text()();
  TextColumn get detailPath => text()();
  IntColumn get score => integer().nullable()();
  IntColumn get contextTokens => integer().nullable()();
  TextColumn get modalities => text()();
  TextColumn get rateLimitText => text().nullable()();
  BoolColumn get noCreditCard => boolean()();
  BoolColumn get verified => boolean()();
  BoolColumn get free => boolean()();
  DateTimeColumn get releasedAt => dateTime().nullable()();
  TextColumn get statusText => text()();

  @override
  Set<Column> get primaryKey => {rowId};
}

/// History of availability probes for individual model rows.
@DataClassName('ProbeRow')
class Probes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get rowId => text()();
  BoolColumn get ok => boolean()();
  TextColumn get message => text()();
  IntColumn get latencyMs => integer()();
  DateTimeColumn get probedAt => dateTime()();

  /// Which probe stage produced the result, e.g. `request` or `response`.
  TextColumn get stage => text().nullable()();

  /// Redacted technical detail (response snippet or exception type).
  TextColumn get technicalDetail => text().nullable()();
}

/// Small key/value store for catalog metadata such as `sourceUpdatedAt`.
@DataClassName('MetaRow')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Providers, Models, Probes, Meta])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device SQLite database in the application documents folder.
  factory AppDatabase.open() => AppDatabase(_openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(probes, probes.stage);
            await m.addColumn(probes, probes.technicalDetail);
          }
        },
      );
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'freellm_finder.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
