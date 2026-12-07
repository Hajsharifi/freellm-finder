import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_usage.dart';

/// The stage of the probe pipeline that produced a [ProbeResult].
enum ProbeStage {
  /// Fetching the model's API details from freellm.net.
  detail,

  /// Reading the stored API key.
  key,

  /// Selecting a probe adapter for the provider.
  adapter,

  /// Sending the request to the provider.
  request,

  /// Interpreting the provider's response.
  response,
}

/// Result of a single availability probe.
class ProbeResult {
  const ProbeResult({
    required this.ok,
    required this.message,
    required this.latency,
    this.stage = ProbeStage.request,
    this.httpStatus,
    this.endpoint,
    this.technicalDetail,
    this.usage,
  });

  /// Whether the provider answered successfully.
  final bool ok;

  /// Persian, user-facing message. Never contains the API key.
  final String message;

  /// How long the probe took.
  final Duration latency;

  /// Which stage of the probe produced this result.
  final ProbeStage stage;

  /// HTTP status code, when a response was received.
  final int? httpStatus;

  /// Safe request URL. Never contains the API key or its query string.
  final String? endpoint;

  /// Redacted technical detail (response snippet or exception type).
  final String? technicalDetail;

  /// The tokens the provider counted for this request, when it reported any.
  ///
  /// Only the counters are kept, never the response body: the usage page is
  /// built from numbers alone.
  final ProbeUsage? usage;
}

/// Sends a minimal request to a provider to verify that a stored key works.
abstract class ProbeAdapter {
  Future<ProbeResult> probe({
    required String baseUrl,
    required String modelId,
    required ProbeAuth auth,
  });
}
