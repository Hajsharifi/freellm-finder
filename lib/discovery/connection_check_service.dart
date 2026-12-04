import 'dart:io';

import 'package:dio/dio.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/probe_request.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// The outcome of checking a provider's base URL.
class ConnectionCheckResult {
  const ConnectionCheckResult({
    required this.addressFound,
    this.suggestedBaseUrl,
    this.httpStatus,
    this.models = const <String>[],
    this.message,
    this.technicalDetail,
  });

  /// Whether one of the candidate URLs reached a model endpoint.
  final bool addressFound;

  /// The candidate that worked, to be written back into the form.
  final String? suggestedBaseUrl;

  /// The HTTP status of the successful (or first failing) request.
  final int? httpStatus;

  /// Model IDs found in the `/models` response.
  final List<String> models;

  /// A Persian, user-facing message. Never contains the API key.
  final String? message;

  /// Redacted technical detail.
  final String? technicalDetail;
}

/// Checks whether a base URL points at a working model endpoint.
///
/// The production implementation is [ConnectionCheckService]. Widget tests
/// override the provider with a fake so no network request is made.
abstract interface class ConnectionChecker {
  /// Checks [baseUrl] and reports the first candidate that answers.
  Future<ConnectionCheckResult> check({
    required String baseUrl,
    required String apiFormat,
    required ProbeAuth auth,
  });
}

/// Checks whether a base URL points at a working model endpoint.
///
/// The check tries the address as typed, then the same address with `/v1`
/// appended, then the same address without a trailing `/v1`. A `401` or `403`
/// means the address is right and only the key is wrong.
class ConnectionCheckService implements ConnectionChecker {
  ConnectionCheckService({
    required Dio dio,
    Duration timeout = const Duration(seconds: 15),
  })  : _dio = dio,
        _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  @override
  Future<ConnectionCheckResult> check({
    required String baseUrl,
    required String apiFormat,
    required ProbeAuth auth,
  }) async {
    final protocol = resolveProtocol(apiFormat: apiFormat, providerSlug: '');
    final candidates = _candidates(baseUrl);
    if (candidates.isEmpty) {
      return const ConnectionCheckResult(
        addressFound: false,
        message: StringsFa.connectionNoBaseUrl,
      );
    }

    String? lastDetail;
    int? lastStatus;

    for (final candidate in candidates) {
      try {
        final response = await _get(candidate, auth, protocol);
        final status = response.statusCode ?? 0;
        lastStatus = status;

        if (status >= 200 && status < 300) {
          final models = _parseModels(response.data, protocol);
          return ConnectionCheckResult(
            addressFound: true,
            suggestedBaseUrl: candidate,
            httpStatus: status,
            models: models,
            message: StringsFa.connectionFoundModels(models.length),
          );
        }

        if (status == 401 || status == 403) {
          return ConnectionCheckResult(
            addressFound: true,
            suggestedBaseUrl: candidate,
            httpStatus: status,
            message: StringsFa.discoveryInvalidKey,
            technicalDetail: redactSecret(_snippet(response.data), auth.apiKey),
          );
        }

        if (status != 404) {
          // Any other status means the endpoint answered but not with a model
          // list; the address is still the right one to keep.
          return ConnectionCheckResult(
            addressFound: true,
            suggestedBaseUrl: candidate,
            httpStatus: status,
            message: StringsFa.discoveryStatusError(status),
            technicalDetail: redactSecret(_snippet(response.data), auth.apiKey),
          );
        }
      } on DioException catch (error) {
        lastDetail = redactSecret(_formatDioError(error), auth.apiKey);
        lastStatus = error.response?.statusCode ?? lastStatus;
      } catch (error) {
        lastDetail = error.runtimeType.toString();
      }
    }

    return ConnectionCheckResult(
      addressFound: false,
      httpStatus: lastStatus,
      message: StringsFa.connectionNetworkError,
      technicalDetail: lastDetail,
    );
  }

  /// The candidate base URLs to try, in order.
  static List<String> _candidates(String baseUrl) {
    var trimmed = baseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.isEmpty) return const <String>[];

    final candidates = <String>[trimmed];
    if (!trimmed.endsWith('/v1')) {
      candidates.add('$trimmed/v1');
    } else {
      candidates.add(trimmed.substring(0, trimmed.length - '/v1'.length));
    }
    return candidates;
  }

  /// Requests the model list of [baseUrl].
  ///
  /// The Gemini endpoint takes the key in the query string, so a bearer token
  /// is not sent as a header there.
  Future<Response<dynamic>> _get(
    String baseUrl,
    ProbeAuth auth,
    ProviderProtocol protocol,
  ) {
    var url = joinProbeUrl(baseUrl, '/models');
    var headers = auth.headers;
    if (protocol == ProviderProtocol.gemini && !auth.isAnonymous) {
      url = Uri.parse(url).replace(
          queryParameters: <String, String>{'key': auth.apiKey}).toString();
      if (auth.headerName == 'Authorization') {
        headers = const <String, String>{};
      }
    }
    return _dio.get<dynamic>(
      url,
      options: Options(
        headers: headers,
        responseType: ResponseType.json,
        validateStatus: (_) => true,
        receiveTimeout: _timeout,
        sendTimeout: _timeout,
      ),
    );
  }

  /// Reads the model IDs from a `/models` response.
  static List<String> _parseModels(Object? data, ProviderProtocol protocol) {
    if (data is! Map) return const <String>[];

    final list =
        protocol == ProviderProtocol.openAi ? data['data'] : data['models'];
    if (list is! List) return const <String>[];

    final models = <String>[];
    for (final item in list) {
      if (item is! Map) continue;
      final raw = item['id'] ?? item['name'];
      if (raw is! String || raw.isEmpty) continue;
      models.add(raw.replaceFirst('models/', ''));
    }
    return models;
  }

  static String _formatDioError(DioException error) {
    final inner = error.error;
    if (inner is SocketException) {
      final os = inner.osError;
      final suffix =
          os == null ? '' : StringsFa.osErrorSuffix(os.errorCode, os.message);
      return '${error.type.name}: ${inner.message}$suffix';
    }
    return '${error.type.name}: ${error.message ?? ''}';
  }

  static String _snippet(Object? data) {
    if (data == null) return '';
    final text = data.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length <= 300 ? text : text.substring(0, 300);
  }
}
