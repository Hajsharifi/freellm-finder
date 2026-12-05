import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/keys/key_store.dart';

/// Exports and imports the probe history, the custom providers and the keys.
class BackupService {
  BackupService({required AppDatabase db, required KeyStore keys})
      : _db = db,
        _keys = keys;

  final AppDatabase _db;
  final KeyStore _keys;

  static const int formatVersion = 1;

  /// Serializes the probe history and the custom providers.
  ///
  /// A backup never contains an API key: it is a plain document that can be
  /// shared or kept around, and a key may only live in the encrypted storage
  /// of the device it belongs to. The keys are exported on their own through
  /// [exportKeys], and only when the user asks for it explicitly.
  Future<String> export() async {
    final probes = await _db.select(_db.probes).get();
    final customProviders = await _db.select(_db.customProviders).get();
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
      'customProviders': [
        for (final provider in customProviders)
          <String, dynamic>{
            'slug': provider.slug,
            'name': provider.name,
            'baseUrl': provider.baseUrl,
            'apiFormat': provider.apiFormat,
            'modelIds': _decodeModelIds(provider.modelIds),
            'authHeader': provider.authHeader,
            'requiresKey': provider.requiresKey,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Serializes the stored API keys on their own.
  ///
  /// The result is a plain-text key dump, not a backup: it carries nothing
  /// but the keys, so it can be pasted into another device. [import] restores
  /// such a dump.
  Future<String> exportKeys() async {
    final data = <String, dynamic>{
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'keys': await _keys.exportAll(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Imports a backup produced by [export], or a key dump produced by
  /// [exportKeys]. Returns the number of probes added.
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

    await _importCustomProviders(decoded['customProviders']);

    return imported;
  }

  /// Restores the custom providers of a backup, upserting them by slug.
  ///
  /// The API key is never part of a backup's custom-provider section, so the
  /// key of a restored provider stays whatever the secure storage holds.
  Future<void> _importCustomProviders(Object? raw) async {
    if (raw is! List) return;

    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final slug = item['slug'];
      final name = item['name'];
      final baseUrl = item['baseUrl'];
      final apiFormat = item['apiFormat'];
      if (slug is! String ||
          slug.trim().isEmpty ||
          !slug.trim().startsWith(CustomProviderRepository.slugPrefix) ||
          name is! String ||
          baseUrl is! String ||
          apiFormat is! String) {
        continue;
      }

      final modelIds = item['modelIds'];
      final models = modelIds is List
          ? modelIds.whereType<String>().toList()
          : const <String>[];
      final authHeader = item['authHeader'];
      final requiresKey = item['requiresKey'];

      final existing = await (_db.select(_db.customProviders)
            ..where((table) => table.slug.equals(slug.trim())))
          .getSingleOrNull();

      await _db.into(_db.customProviders).insertOnConflictUpdate(
            CustomProvidersCompanion.insert(
              slug: slug.trim(),
              name: name,
              baseUrl: baseUrl,
              apiFormat: apiFormat,
              modelIds: jsonEncode(models),
              authHeader: Value(
                authHeader is String && authHeader.trim().isNotEmpty
                    ? authHeader.trim()
                    : null,
              ),
              requiresKey: Value(requiresKey is bool ? requiresKey : true),
              createdAt: existing?.createdAt ?? DateTime.now(),
            ),
          );
    }
  }

  /// Decodes the stored model list of a custom provider.
  static List<String> _decodeModelIds(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>[];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return const <String>[];
    }
  }
}
