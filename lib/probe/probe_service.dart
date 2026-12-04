import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/cohere_v2_adapter.dart';
import 'package:freellm_finder/probe/gemini_native_adapter.dart';
import 'package:freellm_finder/probe/openai_chat_adapter.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

/// Runs a probe for [model] using the connection details in [detail].
///
/// [ProbeService] is the production implementation. Widget tests override
/// `probeServiceProvider` with a fake so no network request is made.
abstract class ProbeRunner {
  Future<ProbeResult> runProbe(FreeModel model, ModelDetail detail);
}

/// Runs availability probes and records their outcomes.
class ProbeService implements ProbeRunner {
  ProbeService({
    required Dio dio,
    required AppDatabase db,
    required KeyStore keys,
  })  : _dio = dio,
        _db = db,
        _keys = keys;

  final Dio _dio;
  final AppDatabase _db;
  final KeyStore _keys;

  /// Picks the adapter for [apiFormat]/[providerSlug].
  ///
  /// Returns null for providers whose APIs cannot be probed with a simple
  /// bearer-token request.
  static ProbeAdapter? adapterFor(
    String apiFormat,
    String providerSlug, {
    Dio? dio,
  }) {
    final format = apiFormat.toLowerCase();
    final slug = providerSlug.toLowerCase();

    if (slug == 'cloudflare-workers-ai' || slug == 'aion-labs') {
      return null;
    }
    if (format.contains('gemini') ||
        format.contains('generatecontent') ||
        slug == 'google-gemini') {
      return GeminiNativeAdapter(dio: dio);
    }
    if (format.contains('cohere') || slug == 'cohere') {
      return CohereV2Adapter(dio: dio);
    }
    return OpenAiChatAdapter(dio: dio);
  }

  /// Probes [model] using the connection details in [detail].
  ///
  /// Every outcome is recorded in the `Probes` table. The stored API key is
  /// never included in the returned message, technical detail, endpoint, or
  /// in any recorded row.
  @override
  Future<ProbeResult> runProbe(FreeModel model, ModelDetail detail) async {
    final stopwatch = Stopwatch()..start();
    String? apiKey;
    ProbeResult result;

    try {
      apiKey = await _keys.read(model.providerSlug);
      if (apiKey == null || apiKey.trim().isEmpty) {
        result = const ProbeResult(
          ok: false,
          message: StringsFa.probeMissingKey,
          latency: Duration.zero,
          stage: ProbeStage.key,
        );
      } else {
        final adapter = adapterFor(
          detail.apiFormat,
          model.providerSlug,
          dio: _dio,
        );
        if (adapter == null) {
          result = const ProbeResult(
            ok: false,
            message: StringsFa.probeUnsupported,
            latency: Duration.zero,
            stage: ProbeStage.adapter,
          );
        } else {
          result = await adapter.probe(
            baseUrl: detail.baseUrl,
            modelId: detail.modelId,
            auth: ProbeAuth.bearer(apiKey),
          );
        }
      }
    } catch (error, _) {
      result = ProbeResult(
        ok: false,
        message: StringsFa.probeUnknownError,
        latency: stopwatch.elapsed,
        stage: ProbeStage.request,
        technicalDetail: error.runtimeType.toString(),
      );
    }

    stopwatch.stop();

    final safeResult = ProbeResult(
      ok: result.ok,
      message: _redact(result.message, apiKey),
      latency: result.latency,
      stage: result.stage,
      httpStatus: result.httpStatus,
      endpoint: _redactNullable(result.endpoint, apiKey),
      technicalDetail: _redactNullable(result.technicalDetail, apiKey),
    );

    await _db.into(_db.probes).insert(
          ProbesCompanion.insert(
            rowId: model.rowId,
            ok: safeResult.ok,
            message: safeResult.message,
            latencyMs: safeResult.latency.inMilliseconds,
            probedAt: DateTime.now(),
            stage: Value(safeResult.stage.name),
            technicalDetail: Value(safeResult.technicalDetail),
          ),
        );

    return safeResult;
  }

  /// Defense in depth: even if an adapter accidentally embeds the key in a
  /// message, it is replaced before the result is returned or stored.
  static String _redact(String message, String? apiKey) {
    if (apiKey == null || apiKey.isEmpty) return message;
    var redacted = message.replaceAll(apiKey, '***');
    final encoded = Uri.encodeComponent(apiKey);
    if (encoded != apiKey) {
      redacted = redacted.replaceAll(encoded, '***');
    }
    return redacted;
  }

  static String? _redactNullable(String? value, String? apiKey) {
    if (value == null) return null;
    return _redact(value, apiKey);
  }
}
