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
import 'package:freellm_finder/data/key_audit_repository.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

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
    int minRedactionLength = defaultRedactionMinLength,
    KeyAuditRepository? auditLog,
  })  : _dio = dio,
        _db = db,
        _keys = keys,
        _minRedactionLength = minRedactionLength,
        _auditLog = auditLog ?? KeyAuditRepository(db);

  final Dio _dio;
  final AppDatabase _db;
  final KeyStore _keys;

  /// The shortest token that is treated as a credential.
  final int _minRedactionLength;

  /// When each key was last used. Holds the slug and the moment, never the key.
  final KeyAuditRepository _auditLog;

  /// Picks the adapter for [apiFormat]/[providerSlug].
  ///
  /// The protocol is resolved by [resolveProtocol], the single place that
  /// decides which API format a provider speaks. Returns null for providers
  /// whose APIs cannot be probed with a simple bearer-token request.
  static ProbeAdapter? adapterFor(
    String apiFormat,
    String providerSlug, {
    Dio? dio,
  }) {
    final slug = providerSlug.toLowerCase();
    if (slug == 'cloudflare-workers-ai' || slug == 'aion-labs') {
      return null;
    }

    switch (resolveProtocol(
      apiFormat: apiFormat,
      providerSlug: providerSlug,
    )) {
      case ProviderProtocol.gemini:
        return GeminiNativeAdapter(dio: dio);
      case ProviderProtocol.cohere:
        return CohereV2Adapter(dio: dio);
      case ProviderProtocol.openAi:
        return OpenAiChatAdapter(dio: dio);
    }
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
      message: redactCredentials(
        result.message,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      latency: result.latency,
      stage: result.stage,
      httpStatus: result.httpStatus,
      endpoint: redactCredentialsNullable(
        result.endpoint,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      technicalDetail: redactCredentialsNullable(
        result.technicalDetail,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      // The counters are numbers, so there is nothing to redact.
      usage: result.usage,
      errorKind: result.errorKind,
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

    // The usage numbers of this request become one row of the local usage
    // report. A provider that reports nothing writes nothing: the numbers are
    // read from the same response the probe was decided on.
    await _db.recordUsageSample(
      providerSlug: model.providerSlug,
      probedAt: DateTime.now(),
      usage: safeResult.usage,
    );

    // The key of this model was just used: the audit row records the moment,
    // and never the key. The write is best-effort, because a probe that
    // answered is worth more than a log line.
    try {
      await _auditLog.record(model.providerSlug, DateTime.now());
    } catch (_) {
      // The audit log is a convenience; a probe result is not.
    }

    return safeResult;
  }
}
