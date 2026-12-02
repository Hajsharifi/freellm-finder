import 'package:dio/dio.dart';

import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_request.dart';

/// Probes Cohere's v2 `/chat` endpoint.
class CohereV2Adapter implements ProbeAdapter {
  CohereV2Adapter({
    Dio? dio,
    Duration timeout = const Duration(seconds: 20),
  })  : _dio = dio ?? Dio(),
        _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  @override
  Future<ProbeResult> probe({
    required String baseUrl,
    required String modelId,
    required String apiKey,
  }) {
    return sendProbeRequest(
      dio: _dio,
      url: joinProbeUrl(baseUrl, '/chat'),
      headers: <String, String>{'Authorization': 'Bearer $apiKey'},
      body: <String, dynamic>{
        'model': modelId,
        'messages': <Map<String, String>>[
          <String, String>{'role': 'user', 'content': 'ping'},
        ],
        'max_tokens': 16,
      },
      timeout: _timeout,
    );
  }
}
