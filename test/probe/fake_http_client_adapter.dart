import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Handles a captured probe request and returns a canned response.
typedef FakeProbeHandler = FutureOr<ResponseBody> Function(
  RequestOptions options,
  String body,
);

/// A request captured by [FakeHttpClientAdapter].
class RecordedProbeRequest {
  const RecordedProbeRequest({required this.options, required this.body});

  final RequestOptions options;
  final String body;
}

/// Minimal [HttpClientAdapter] that records requests and returns canned
/// responses, so probe adapters can be tested without a network.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this._handler);

  final FakeProbeHandler _handler;
  final List<RecordedProbeRequest> requests = <RecordedProbeRequest>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    final body = utf8.decode(bytes);
    requests.add(RecordedProbeRequest(options: options, body: body));
    return _handler(options, body);
  }

  @override
  void close({bool force = false}) {}
}

/// Builds a JSON response body with the given status code.
ResponseBody jsonResponse(Object? data, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

/// Builds a non-JSON response body with the given status code.
ResponseBody textResponse(String body, int statusCode) {
  return ResponseBody.fromString(
    body,
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>['text/html'],
    },
  );
}

/// Wraps [adapter] in a [Dio] instance suitable for adapter tests.
Dio dioWith(FakeHttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://probe.test'));
  dio.httpClientAdapter = adapter;
  return dio;
}
