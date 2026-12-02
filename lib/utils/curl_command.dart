import 'package:freellm_finder/probe/probe_request.dart';

/// Builds a copy-ready `curl` command for [modelId] on [baseUrl].
///
/// The command always uses the literal `$API_KEY` placeholder, so a real key is
/// never embedded in copied text. The endpoint shape follows [apiFormat] the
/// same way the probe adapters do.
String buildCurlCommand({
  required String baseUrl,
  required String modelId,
  required String apiFormat,
}) {
  final format = apiFormat.toLowerCase();

  if (format.contains('gemini') || format.contains('generatecontent')) {
    final url = joinProbeUrl(baseUrl, '/models/$modelId:generateContent');
    return 'curl "$url?key=\$API_KEY" \\\n'
        '  -H "Content-Type: application/json" \\\n'
        "  -d '{\"contents\":[{\"parts\":[{\"text\":\"ping\"}]}],"
        "\"generationConfig\":{\"maxOutputTokens\":16}}'";
  }

  final path = format.contains('cohere') ? '/chat' : '/chat/completions';
  final url = joinProbeUrl(baseUrl, path);
  return 'curl $url \\\n'
      '  -H "Authorization: Bearer \$API_KEY" \\\n'
      '  -H "Content-Type: application/json" \\\n'
      "  -d '{\"model\":\"$modelId\",\"messages\":[{\"role\":\"user\","
      "\"content\":\"ping\"}],\"max_tokens\":16}'";
}
