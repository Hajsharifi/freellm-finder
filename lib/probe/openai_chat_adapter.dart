import 'package:dio/dio.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_request.dart';

/// Probes OpenAI-compatible `/chat/completions` endpoints.
class OpenAiChatAdapter implements ProbeAdapter {
  OpenAiChatAdapter({
    Dio? dio,
    Duration timeout = const Duration(seconds: 20),
    int maxTokens = 16,
  })  : _dio = dio ?? Dio(),
        _timeout = timeout,
        _maxTokens = maxTokens;

  final Dio _dio;
  final Duration _timeout;
  final int _maxTokens;

  @override
  Future<ProbeResult> probe({
    required String baseUrl,
    required String modelId,
    required ProbeAuth auth,
  }) {
    return sendProbeRequest(
      dio: _dio,
      url: joinProbeUrl(baseUrl, '/chat/completions'),
      headers: auth.headers,
      body: <String, dynamic>{
        'model': modelId,
        'messages': <Map<String, String>>[
          <String, String>{'role': 'user', 'content': 'ping'},
        ],
        'max_tokens': _maxTokens,
      },
      timeout: _timeout,
      // The model travels in the body, so a 404 cannot tell a wrong path from
      // a wrong model.
      notFoundMessage: StringsFa.probeEndpointOrModel,
    );
  }
}
