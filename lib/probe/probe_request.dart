import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_usage.dart';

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
/// probe result. [ProbeResult.endpoint] is stripped of its query string
/// because some providers (Gemini) carry the key there.
///
/// [notFoundMessage] is what a 404 means for this endpoint. A provider that
/// carries the model in the URL reports a missing model; a provider that
/// carries it in the body cannot tell a wrong path from a wrong model, so
/// the message names both.
Future<ProbeResult> sendProbeRequest({
  required Dio dio,
  required String url,
  required Map<String, dynamic> body,
  required Map<String, String> headers,
  required Duration timeout,
  String notFoundMessage = StringsFa.probeModelNotFound,
}) async {
  final stopwatch = Stopwatch()..start();
  final endpoint = _safeEndpoint(url);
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
            connectTimeout: timeout > const Duration(seconds: 6)
                ? const Duration(seconds: 6)
                : timeout,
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
          stage: ProbeStage.response,
          httpStatus: status,
          endpoint: endpoint,
          technicalDetail: 'non-JSON body: ${_snippet(response.data)}',
        );
      }
      return ProbeResult(
        ok: true,
        message: StringsFa.probeSuccess,
        latency: stopwatch.elapsed,
        stage: ProbeStage.response,
        httpStatus: status,
        endpoint: endpoint,
        usage: ProbeUsage.fromResponse(response.data),
      );
    }

    return ProbeResult(
      ok: false,
      message: _messageForStatus(status, notFoundMessage: notFoundMessage),
      latency: stopwatch.elapsed,
      stage: ProbeStage.response,
      httpStatus: status,
      endpoint: endpoint,
      technicalDetail: _snippet(response.data),
    );
  } on TimeoutException {
    return ProbeResult(
      ok: false,
      message: StringsFa.probeTimeout,
      latency: stopwatch.elapsed,
      stage: ProbeStage.request,
      endpoint: endpoint,
      technicalDetail: 'timeout after ${timeout.inSeconds}s',
      errorKind: ProbeErrorKind.timeout,
    );
  } on DioException catch (error) {
    final isResponseError = error.type == DioExceptionType.badResponse;
    final (message, errorKind) = _messageForDioException(
      error,
      notFoundMessage: notFoundMessage,
    );
    return ProbeResult(
      ok: false,
      message: message,
      latency: stopwatch.elapsed,
      stage: isResponseError ? ProbeStage.response : ProbeStage.request,
      httpStatus: error.response?.statusCode,
      endpoint: endpoint,
      technicalDetail: isResponseError
          ? _snippet(error.response?.data)
          : _formatDioError(error),
      errorKind: errorKind,
    );
  } catch (error) {
    return ProbeResult(
      ok: false,
      message: StringsFa.probeNetworkError,
      latency: stopwatch.elapsed,
      stage: ProbeStage.request,
      endpoint: endpoint,
      technicalDetail: error.runtimeType.toString(),
      errorKind: ProbeErrorKind.network,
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

/// Returns a short, whitespace-collapsed snippet of [data] for diagnostics.
///
/// Maps and lists are JSON-encoded first. The snippet is capped at 300
/// characters so a large error body cannot flood the UI or the database.
String _snippet(Object? data) {
  if (data == null) return '';
  String text;
  if (data is Map || data is List) {
    try {
      text = jsonEncode(data);
    } on JsonUnsupportedObjectError {
      text = data.toString();
    }
  } else {
    text = data.toString();
  }
  final collapsed = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.length <= 300) return collapsed;
  return collapsed.substring(0, 300);
}

/// Removes the query string and fragment from [url].
///
/// Gemini sends its key as a `?key=` query parameter, so the endpoint shown
/// to the user must never include the query string.
String _safeEndpoint(String url) {
  final withoutFragment = url.split('#').first;
  return withoutFragment.split('?').first;
}

String _messageForStatus(int status, {String? notFoundMessage}) {
  switch (status) {
    case 401:
      return StringsFa.probeInvalidKey;
    case 403:
      // The provider understood the credential and refused it: the key is not
      // allowed to use this service or this model.
      return StringsFa.probeNoAccess;
    case 404:
      // The service did not serve this model.
      return notFoundMessage ?? StringsFa.probeModelNotFound;
    case 429:
      return StringsFa.probeRateLimited;
    default:
      return StringsFa.probeStatusError(status);
  }
}

String _formatDioError(DioException error) {
  final inner = error.error;
  if (inner is SocketException) {
    final os = inner.osError;
    final suffix = os == null ? '' : ' (کد ${os.errorCode}: ${os.message})';
    return '${error.type.name}: ${inner.message}$suffix';
  }
  return '${error.type.name}: ${error.message ?? ''}';
}

(String, ProbeErrorKind?) _messageForDioException(
  DioException error, {
  String? notFoundMessage,
}) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return (StringsFa.probeTimeout, ProbeErrorKind.timeout);
    case DioExceptionType.badResponse:
      return (
        _messageForStatus(
          error.response?.statusCode ?? 0,
          notFoundMessage: notFoundMessage,
        ),
        null,
      );
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      return (StringsFa.probeNetworkError, ProbeErrorKind.network);
  }
}
