/// Result of a single availability probe.
class ProbeResult {
  const ProbeResult({
    required this.ok,
    required this.message,
    required this.latency,
  });

  /// Whether the provider answered successfully.
  final bool ok;

  /// Persian, user-facing message. Never contains the API key.
  final String message;

  /// How long the probe took.
  final Duration latency;
}

/// Sends a minimal request to a provider to verify that a stored key works.
abstract class ProbeAdapter {
  Future<ProbeResult> probe({
    required String baseUrl,
    required String modelId,
    required String apiKey,
  });
}
