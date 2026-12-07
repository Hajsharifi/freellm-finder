import 'package:dio/dio.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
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
    required ProbeAuth auth,
  }) {
    final url = joinProbeUrl(baseUrl, '/models/$modelId:generateContent');
    final uri = auth.isAnonymous
        ? Uri.parse(url)
        : Uri.parse(url)
            .replace(queryParameters: <String, String>{'key': auth.apiKey});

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
      // The Gemini endpoint carries the model in the URL, so a 404 means the
      // service does not know that model.
      notFoundMessage: StringsFa.probeModelNotFound,
    );
  }
}
