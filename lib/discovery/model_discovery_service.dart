import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/probe_request.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// A model ID returned by a provider's `/models` endpoint.
class DiscoveredModel {
  const DiscoveredModel({required this.id, this.displayName});

  final String id;
  final String? displayName;
}

/// Outcome of a model-discovery request.
class DiscoveryResult {
  const DiscoveryResult({
    required this.models,
    this.error,
    this.httpStatus,
    this.technicalDetail,
  });

  final List<DiscoveredModel> models;
  final String? error;
  final int? httpStatus;
  final String? technicalDetail;

  bool get ok => error == null;
}

/// Discovers the models a provider API key can access.
class ModelDiscoveryService {
  ModelDiscoveryService({
    required Dio dio,
    Duration timeout = const Duration(seconds: 10),
  }) : _dio = dio,
       _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  Future<DiscoveryResult> discover(
    ProviderInfo provider,
    ProbeAuth auth,
  ) async {
    final baseUrl = provider.baseUrl;
    if (baseUrl == null || baseUrl.trim().isEmpty) {
      return const DiscoveryResult(
        models: <DiscoveredModel>[],
        error: StringsFa.discoveryNoBaseUrl,
      );
    }

    // A custom provider with a hand-written model list needs no request.
    if (provider.isCustom && provider.modelIds.isNotEmpty) {
      return DiscoveryResult(
        models: provider.modelIds.map((id) => DiscoveredModel(id: id)).toList(),
      );
    }

    try {
      switch (_protocolFor(provider)) {
        case ProviderProtocol.gemini:
          return await _discoverGemini(baseUrl, auth);
        case ProviderProtocol.cohere:
          return await _discoverCohere(baseUrl, auth);
        case ProviderProtocol.openAi:
          return await _discoverOpenAi(baseUrl, auth);
      }
    } on DioException catch (error) {
      return _errorFromDio(error, apiKey: auth.apiKey);
    } catch (error) {
      return DiscoveryResult(
        models: const <DiscoveredModel>[],
        error: StringsFa.discoveryNetworkError,
        technicalDetail: error.runtimeType.toString(),
      );
    }
  }

  Future<DiscoveryResult> _discoverOpenAi(
    String baseUrl,
    ProbeAuth auth,
  ) async {
    final response = await _get(
      joinProbeUrl(baseUrl, '/models'),
      headers: auth.headers,
    );
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      return _errorFromStatus(status, response.data, apiKey: auth.apiKey);
    }

    final data = response.data;
    final list = data is Map ? data['data'] : null;
    if (list is! List) {
      return DiscoveryResult(
        models: const <DiscoveredModel>[],
        error: StringsFa.discoveryMalformed,
        httpStatus: status,
        technicalDetail: redactSecret(_snippet(data), auth.apiKey),
      );
    }

    final models = <DiscoveredModel>[];
    for (final item in list) {
      if (item is! Map) continue;
      final id = item['id'];
      if (id is! String || id.isEmpty || _isNonChat(id)) continue;
      models.add(DiscoveredModel(id: id));
    }
    return DiscoveryResult(models: models);
  }

  Future<DiscoveryResult> _discoverGemini(
    String baseUrl,
    ProbeAuth auth,
  ) async {
    final url = joinProbeUrl(baseUrl, '/models');
    final uri = auth.isAnonymous
        ? Uri.parse(url)
        : Uri.parse(
            url,
          ).replace(queryParameters: <String, String>{'key': auth.apiKey});
    final response = await _get(uri.toString());
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      return _errorFromStatus(status, response.data, apiKey: auth.apiKey);
    }

    final data = response.data;
    final list = data is Map ? data['models'] : null;
    if (list is! List) {
      return DiscoveryResult(
        models: const <DiscoveredModel>[],
        error: StringsFa.discoveryMalformed,
        httpStatus: status,
        technicalDetail: redactSecret(_snippet(data), auth.apiKey),
      );
    }

    final models = <DiscoveredModel>[];
    for (final item in list) {
      if (item is! Map) continue;
      final name = item['name'];
      if (name is! String || name.isEmpty) continue;
      final methods = item['supportedGenerationMethods'];
      if (methods is List && !methods.contains('generateContent')) continue;
      final id = name.replaceFirst('models/', '');
      if (_isNonChat(id)) continue;
      final displayName = item['displayName'];
      models.add(
        DiscoveredModel(
          id: id,
          displayName: displayName is String ? displayName : null,
        ),
      );
    }
    return DiscoveryResult(models: models);
  }

  Future<DiscoveryResult> _discoverCohere(
    String baseUrl,
    ProbeAuth auth,
  ) async {
    final response = await _get(
      joinProbeUrl(baseUrl, '/models'),
      headers: auth.headers,
    );
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      return _errorFromStatus(status, response.data, apiKey: auth.apiKey);
    }

    final data = response.data;
    final list = data is Map ? data['models'] : null;
    if (list is! List) {
      return DiscoveryResult(
        models: const <DiscoveredModel>[],
        error: StringsFa.discoveryMalformed,
        httpStatus: status,
        technicalDetail: redactSecret(_snippet(data), auth.apiKey),
      );
    }

    final models = <DiscoveredModel>[];
    for (final item in list) {
      if (item is! Map) continue;
      final name = item['name'];
      if (name is! String || name.isEmpty) continue;
      final endpoints = item['endpoints'];
      if (endpoints is List && !endpoints.contains('chat')) continue;
      if (_isNonChat(name)) continue;
      models.add(DiscoveredModel(id: name));
    }
    return DiscoveryResult(models: models);
  }

  Future<Response<dynamic>> _get(String url, {Map<String, String>? headers}) {
    return _dio.get<dynamic>(
      url,
      options: Options(
        headers: headers,
        responseType: ResponseType.json,
        validateStatus: (_) => true,
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: _timeout,
        sendTimeout: _timeout,
      ),
    );
  }

  static ProviderProtocol _protocolFor(ProviderInfo provider) {
    return resolveProtocol(
      apiFormat: provider.apiFormat,
      providerSlug: provider.slug,
      verifiedProtocols: provider.verifiedProtocols,
    );
  }

  static bool _isNonChat(String id) {
    final lower = id.toLowerCase();
    const excluded = <String>[
      'embed',
      'tts',
      'whisper',
      'dall-e',
      'moderation',
      'rerank',
      'transcribe',
      'speech',
    ];
    return excluded.any(lower.contains);
  }

  /// Maps a failed response to a discovery error.
  ///
  /// The response snippet is redacted with the API key: a provider or proxy
  /// can echo the submitted credential — the Gemini endpoint even carries it
  /// in the query string — and the snippet is shown to the user.
  static DiscoveryResult _errorFromStatus(
    int status,
    Object? data, {
    String? apiKey,
  }) {
    final message = switch (status) {
      401 || 403 => StringsFa.discoveryInvalidKey,
      404 => StringsFa.discoveryNoEndpoint,
      429 => StringsFa.discoveryRateLimited,
      _ => StringsFa.discoveryStatusError(status),
    };
    return DiscoveryResult(
      models: const <DiscoveredModel>[],
      error: message,
      httpStatus: status,
      technicalDetail: redactSecret(_snippet(data), apiKey),
    );
  }

  static DiscoveryResult _errorFromDio(DioException error, {String? apiKey}) {
    final status = error.response?.statusCode;
    if (status != null) {
      return _errorFromStatus(status, error.response?.data, apiKey: apiKey);
    }
    return DiscoveryResult(
      models: const <DiscoveredModel>[],
      error: StringsFa.discoveryNetworkError,
      technicalDetail: redactSecret(_formatDioError(error), apiKey),
    );
  }

  static String _formatDioError(DioException error) {
    final inner = error.error;
    if (inner is SocketException) {
      final os = inner.osError;
      final suffix = os == null ? '' : ' (کد ${os.errorCode}: ${os.message})';
      return '${error.type.name}: ${inner.message}$suffix';
    }
    return '${error.type.name}: ${error.message ?? ''}';
  }

  static String _snippet(Object? data) {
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
    return collapsed.length <= 300 ? collapsed : collapsed.substring(0, 300);
  }
}
