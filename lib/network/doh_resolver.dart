import 'package:dio/dio.dart';

/// Resolves hostnames through DNS-over-HTTPS.
///
/// Tries several IP-based JSON endpoints in order, so a network that blocks one
/// provider (for example Cloudflare's `1.1.1.1`) can still resolve through
/// another (for example Google's `8.8.8.8`).
class DohResolver {
  DohResolver({
    Dio? dio,
    List<String>? endpoints,
    this.ttl = const Duration(minutes: 10),
  })  : _dio = dio ?? Dio(),
        endpoints = endpoints ?? defaultEndpoints;

  /// IP-based JSON DoH endpoints. IPs avoid needing the system DNS.
  static const List<String> defaultEndpoints = <String>[
    'https://1.1.1.1/dns-query',
    'https://1.0.0.1/dns-query',
    'https://8.8.8.8/resolve',
    'https://8.8.4.4/resolve',
  ];

  final Dio _dio;
  final List<String> endpoints;
  final Duration ttl;

  final Map<String, _CacheEntry> _cache = <String, _CacheEntry>{};

  /// The endpoint that produced the last successful answer.
  String? lastEndpoint;

  /// The last failure seen while resolving, for diagnostics.
  Object? lastError;

  /// Returns the first IPv4 address for [host], or null when every endpoint
  /// fails.
  Future<String?> resolve(String host) async {
    final cached = _cache[host];
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return cached.ip;
    }

    lastError = null;
    for (final endpoint in endpoints) {
      final ip = await _query(endpoint, host);
      if (ip != null) {
        lastEndpoint = endpoint;
        _cache[host] = _CacheEntry(ip, DateTime.now().add(ttl));
        return ip;
      }
    }
    return null;
  }

  Future<String?> _query(String endpoint, String host) async {
    try {
      final response = await _dio.get<dynamic>(
        endpoint,
        queryParameters: <String, String>{'name': host, 'type': 'A'},
        options: Options(
          headers: <String, String>{'Accept': 'application/dns-json'},
          responseType: ResponseType.json,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      if (response.statusCode != 200) {
        lastError = 'HTTP ${response.statusCode} from $endpoint';
        return null;
      }

      final data = response.data;
      final answers = data is Map ? data['Answer'] : null;
      if (answers is! List) {
        final status = data is Map ? data['Status'] : null;
        lastError = 'no answer from $endpoint (status: $status)';
        return null;
      }

      for (final answer in answers) {
        if (answer is Map && answer['type'] == 1) {
          final ip = answer['data'];
          if (ip is String && ip.isNotEmpty) return ip;
        }
      }
      lastError = 'no A record from $endpoint';
      return null;
    } catch (error) {
      lastError = error;
      return null;
    }
  }

  void close() => _dio.close();
}

class _CacheEntry {
  const _CacheEntry(this.ip, this.expiresAt);

  final String ip;
  final DateTime expiresAt;
}
