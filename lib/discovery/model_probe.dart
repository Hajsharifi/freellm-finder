import 'package:dio/dio.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/cohere_v2_adapter.dart';
import 'package:freellm_finder/probe/gemini_native_adapter.dart';
import 'package:freellm_finder/probe/openai_chat_adapter.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

/// Probes a single discovered model with the smallest possible request.
class ModelProbe {
  ModelProbe({
    required Dio dio,
    Duration timeout = const Duration(seconds: 20),
  })  : _dio = dio,
        _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  Future<ProbeResult> probe({
    required ProviderInfo provider,
    required String modelId,
    required String apiKey,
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

    var result = await _adapterFor(provider, maxTokens: 1).probe(
      baseUrl: baseUrl,
      modelId: modelId,
      auth: ProbeAuth.bearer(apiKey),
    );

    // Some reasoning models reject `max_tokens: 1`; retry once with 16.
    if (!result.ok && result.httpStatus == 400) {
      result = await _adapterFor(provider, maxTokens: 16).probe(
        baseUrl: baseUrl,
        modelId: modelId,
        auth: ProbeAuth.bearer(apiKey),
      );
    }
    return result;
  }

  ProbeAdapter _adapterFor(ProviderInfo provider, {required int maxTokens}) {
    final slug = provider.slug.toLowerCase();
    final protocols = provider.verifiedProtocols.join(' ').toLowerCase();
    if (slug == 'google-gemini' ||
        protocols.contains('gemini') ||
        protocols.contains('generatecontent')) {
      return GeminiNativeAdapter(
        dio: _dio,
        timeout: _timeout,
        maxOutputTokens: maxTokens,
      );
    }
    if (slug == 'cohere' || protocols.contains('cohere')) {
      return CohereV2Adapter(
        dio: _dio,
        timeout: _timeout,
        maxTokens: maxTokens,
      );
    }
    return OpenAiChatAdapter(
      dio: _dio,
      timeout: _timeout,
      maxTokens: maxTokens,
    );
  }
}
