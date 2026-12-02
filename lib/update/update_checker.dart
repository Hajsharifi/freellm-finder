import 'dart:convert';

import 'package:http/http.dart' as http;

/// Information about the latest published release.
class UpdateInfo {
  const UpdateInfo({
    required this.latestVersion,
    required this.releaseUrl,
    required this.isNewer,
  });

  final String latestVersion;
  final String releaseUrl;
  final bool isNewer;
}

const String releasesApiUrl =
    'https://api.github.com/repos/Hajsharifi/freellm-finder/releases/latest';

/// Fetches the latest GitHub release and compares it with [currentVersion].
///
/// Returns null when the release cannot be fetched or parsed.
Future<UpdateInfo?> checkForUpdate({
  required String currentVersion,
  http.Client? client,
}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .get(
          Uri.parse(releasesApiUrl),
          headers: const {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final tag = (data['tag_name'] as String?)?.trim();
    final url = data['html_url'] as String?;
    if (tag == null || tag.isEmpty || url == null || url.isEmpty) return null;

    final latest = _normalize(tag);
    return UpdateInfo(
      latestVersion: latest,
      releaseUrl: url,
      isNewer: isVersionNewer(latest, currentVersion),
    );
  } catch (_) {
    return null;
  } finally {
    if (client == null) httpClient.close();
  }
}

/// Whether [latest] is a newer semantic version than [current].
bool isVersionNewer(String latest, String current) {
  final a = _parse(latest);
  final b = _parse(current);
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

String _normalize(String tag) => tag.startsWith('v') ? tag.substring(1) : tag;

List<int> _parse(String version) {
  final core = version.split('+').first.split('-').first;
  final parts = core.split('.');
  return List<int>.generate(3, (index) {
    if (index >= parts.length) return 0;
    return int.tryParse(parts[index]) ?? 0;
  });
}
