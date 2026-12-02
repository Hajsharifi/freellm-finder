import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

/// Exports and imports probe history (and optionally API keys).
class BackupService {
  BackupService({required AppDatabase db, required KeyStore keys})
      : _db = db,
        _keys = keys;

  final AppDatabase _db;
  final KeyStore _keys;

  static const int formatVersion = 1;

  /// Serializes the probe history, and optionally the stored API keys.
  Future<String> export({bool includeKeys = false}) async {
    final probes = await _db.select(_db.probes).get();
    final data = <String, dynamic>{
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'probes': probes
          .map(
            (probe) => <String, dynamic>{
              'rowId': probe.rowId,
              'ok': probe.ok,
              'message': probe.message,
              'latencyMs': probe.latencyMs,
              'probedAt': probe.probedAt.toIso8601String(),
              'stage': probe.stage,
              'technicalDetail': probe.technicalDetail,
            },
          )
          .toList(),
    };
    if (includeKeys) {
      data['keys'] = await _keys.exportAll();
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Imports a backup produced by [export]. Returns the number of probes added.
  Future<int> import(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup file');
    }

    var imported = 0;
    final probes = decoded['probes'];
    if (probes is List) {
      for (final item in probes) {
        if (item is! Map<String, dynamic>) continue;
        final rowId = item['rowId'];
        final ok = item['ok'];
        final message = item['message'];
        final latencyMs = item['latencyMs'];
        final probedAt = item['probedAt'];
        if (rowId is! String ||
            ok is! bool ||
            message is! String ||
            latencyMs is! int ||
            probedAt is! String) {
          continue;
        }
        await _db.into(_db.probes).insert(
              ProbesCompanion.insert(
                rowId: rowId,
                ok: ok,
                message: message,
                latencyMs: latencyMs,
                probedAt: DateTime.parse(probedAt),
                stage: Value(item['stage'] as String?),
                technicalDetail: Value(item['technicalDetail'] as String?),
              ),
            );
        imported++;
      }
    }

    final keys = decoded['keys'];
    if (keys is Map<String, dynamic>) {
      for (final entry in keys.entries) {
        final value = entry.value;
        if (value is String && value.trim().isNotEmpty) {
          await _keys.save(entry.key, value);
        }
      }
    }

    return imported;
  }
}
