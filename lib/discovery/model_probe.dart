import 'package:dio/dio.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/cohere_v2_adapter.dart';
import 'package:freellm_finder/probe/gemini_native_adapter.dart';
import 'package:freellm_finder/probe/openai_chat_adapter.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// Probes a single discovered model with the smallest possible request.
class ModelProbe {
  ModelProbe({required Dio dio, Duration timeout = const Duration(seconds: 12)})
    : _dio = dio,
      _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  Future<ProbeResult> probe({
    required ProviderInfo provider,
    required String modelId,
    required ProbeAuth auth,
  }) async {
    final baseUrl = provider.baseUrl;
    if (baseUrl == null || baseUrl.trim().isEmpty) {
      return const ProbeResult(
        ok: false,
        message: StringsFa.discoveryNoBaseUrl,
        latency: Duration.zero,
        stage: ProbeStage.detail,
      );
    }

    var result = await _adapterFor(
      provider,
      maxTokens: 1,
    ).probe(baseUrl: baseUrl, modelId: modelId, auth: auth);

    // Some reasoning models reject `max_tokens: 1`; retry once with 16.
    if (!result.ok && result.httpStatus == 400) {
      result = await _adapterFor(
        provider,
        maxTokens: 16,
      ).probe(baseUrl: baseUrl, modelId: modelId, auth: auth);
    }
    return _redacted(result, auth.apiKey);
  }

  /// Removes the API key from a probe result.
  ///
  /// The response snippet of a failed probe is shown to the user and stored
  /// in the live-model table. A provider that echoes the submitted credential
  /// — the Gemini endpoint even carries it in the query string — must not be
  /// able to put it on screen.
  static ProbeResult _redacted(ProbeResult result, String apiKey) {
    if (apiKey.isEmpty) return result;
    return ProbeResult(
      ok: result.ok,
      message: redactSecret(result.message, apiKey),
      latency: result.latency,
      stage: result.stage,
      httpStatus: result.httpStatus,
      endpoint: redactSecretNullable(result.endpoint, apiKey),
      technicalDetail: redactSecretNullable(result.technicalDetail, apiKey),
      usage: result.usage,
      errorKind: result.errorKind,
    );
  }

  ProbeAdapter _adapterFor(ProviderInfo provider, {required int maxTokens}) {
    switch (resolveProtocol(
      apiFormat: provider.apiFormat,
      providerSlug: provider.slug,
      verifiedProtocols: provider.verifiedProtocols,
    )) {
      case ProviderProtocol.gemini:
        return GeminiNativeAdapter(
          dio: _dio,
          timeout: _timeout,
          maxOutputTokens: maxTokens,
        );
      case ProviderProtocol.cohere:
        return CohereV2Adapter(
          dio: _dio,
          timeout: _timeout,
          maxTokens: maxTokens,
        );
      case ProviderProtocol.openAi:
        return OpenAiChatAdapter(
          dio: _dio,
          timeout: _timeout,
          maxTokens: maxTokens,
        );
    }
  }
}
