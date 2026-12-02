import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';

/// Joins a provider base URL with a path, avoiding duplicate slashes.
String joinProbeUrl(String baseUrl, String path) {
  final trimmed = baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;
  return '$trimmed$path';
}

/// Sends [body] to [url] and maps the outcome to a [ProbeResult].
///
/// The request URL, headers, body, and any underlying exception are never
/// copied into the returned message, so an API key cannot leak through a
/// probe result.
Future<ProbeResult> sendProbeRequest({
  required Dio dio,
  required String url,
  required Map<String, dynamic> body,
  required Map<String, String> headers,
  required Duration timeout,
}) async {
  final stopwatch = Stopwatch()..start();
  try {
    final response = await dio
        .post<dynamic>(
          url,
          data: body,
          options: Options(
            headers: headers,
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
            validateStatus: (_) => true,
            sendTimeout: timeout,
            receiveTimeout: timeout,
          ),
        )
        .timeout(timeout);

    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) {
      if (_isMalformed(response.data)) {
        return ProbeResult(
          ok: false,
          message: StringsFa.probeMalformed,
          latency: stopwatch.elapsed,
        );
      }
      return ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: stopwatch.elapsed,
      );
    }

    return ProbeResult(
      ok: false,
      message: _messageForStatus(status),
      latency: stopwatch.elapsed,
    );
  } on TimeoutException {
    return ProbeResult(
      ok: false,
      message: StringsFa.probeTimeout,
      latency: stopwatch.elapsed,
    );
  } on DioException catch (error) {
    return ProbeResult(
      ok: false,
      message: _messageForDioException(error),
      latency: stopwatch.elapsed,
    );
  } catch (_) {
    return ProbeResult(
      ok: false,
      message: StringsFa.probeNetworkError,
      latency: stopwatch.elapsed,
    );
  }
}

/// A 2xx response with a non-empty body that is not JSON is treated as a
/// malformed provider response. Empty bodies are accepted because some
/// providers answer successful probes without a payload.
bool _isMalformed(Object? data) {
  if (data is Map || data is List) return false;
  if (data is! String) return false;
  final trimmed = data.trim();
  if (trimmed.isEmpty) return false;
  try {
    jsonDecode(trimmed);
    return false;
  } on FormatException {
    return true;
  }
}

String _messageForStatus(int status) {
  switch (status) {
    case 401:
      return StringsFa.probeInvalidKey;
    case 429:
      return StringsFa.probeRateLimited;
    default:
      return StringsFa.probeStatusError(status);
  }
}

String _messageForDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return StringsFa.probeTimeout;
    case DioExceptionType.badResponse:
      return _messageForStatus(error.response?.statusCode ?? 0);
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      return StringsFa.probeNetworkError;
  }
}
