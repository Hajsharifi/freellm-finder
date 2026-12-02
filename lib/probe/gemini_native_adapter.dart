import 'package:dio/dio.dart';

import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_request.dart';

/// Probes Gemini's native `generateContent` endpoint.
class GeminiNativeAdapter implements ProbeAdapter {
  GeminiNativeAdapter({
    Dio? dio,
    Duration timeout = const Duration(seconds: 20),
    int maxOutputTokens = 16,
  })  : _dio = dio ?? Dio(),
        _timeout = timeout,
        _maxOutputTokens = maxOutputTokens;

  final Dio _dio;
  final Duration _timeout;
  final int _maxOutputTokens;

  @override
  Future<ProbeResult> probe({
    required String baseUrl,
    required String modelId,
    required String apiKey,
  }) {
    final uri = Uri.parse(
      joinProbeUrl(baseUrl, '/models/$modelId:generateContent'),
    ).replace(queryParameters: <String, String>{'key': apiKey});

    return sendProbeRequest(
      dio: _dio,
      url: uri.toString(),
      headers: const <String, String>{},
      body: <String, dynamic>{
        'contents': <Map<String, dynamic>>[
          <String, dynamic>{
            'parts': <Map<String, String>>[
              <String, String>{'text': 'ping'},
            ],
          },
        ],
        'generationConfig': <String, dynamic>{
          'maxOutputTokens': _maxOutputTokens,
        },
      },
      timeout: _timeout,
    );
  }
}
