import 'package:dio/dio.dart';

/// Resolves hostnames through DNS-over-HTTPS (Cloudflare by default).
///
/// The endpoint is an IP address, so it does not need the system DNS. This lets
/// the app reach provider APIs even when the device's DNS is filtered.
class DohResolver {
  DohResolver({
    Dio? dio,
    this.endpoint = 'https://1.1.1.1/dns-query',
    this.ttl = const Duration(minutes: 10),
  }) : _dio = dio ?? Dio();

  final Dio _dio;
  final String endpoint;
  final Duration ttl;

  final Map<String, _CacheEntry> _cache = <String, _CacheEntry>{};

  /// Returns the first IPv4 address for [host], or null when resolution fails.
  Future<String?> resolve(String host) async {
    final cached = _cache[host];
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return cached.ip;
    }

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
      if (response.statusCode != 200) return null;

      final data = response.data;
      final answers = data is Map ? data['Answer'] : null;
      if (answers is! List) return null;

      for (final answer in answers) {
        if (answer is Map && answer['type'] == 1) {
          final ip = answer['data'];
          if (ip is String && ip.isNotEmpty) {
            _cache[host] = _CacheEntry(
              ip,
              DateTime.now().add(ttl),
            );
            return ip;
          }
        }
      }
      return null;
    } catch (_) {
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
