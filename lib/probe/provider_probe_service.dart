import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_service.dart';

/// The result of probing a single model as part of a provider batch.
class ProviderProbeOutcome {
  const ProviderProbeOutcome({required this.model, required this.result});

  final FreeModel model;
  final ProbeResult result;
}

/// The result of probing a sample of a provider's models.
class ProviderProbeSummary {
  const ProviderProbeSummary({
    required this.providerSlug,
    required this.outcomes,
    required this.stoppedEarly,
    this.error,
    this.technicalDetail,
  });

  final String providerSlug;
  final List<ProviderProbeOutcome> outcomes;

  /// True when a `429` response stopped the batch before every selected model
  /// was probed.
  final bool stoppedEarly;

  /// A Persian, user-facing message when the batch could not run at all.
  final String? error;

  /// Redacted technical detail for [error].
  final String? technicalDetail;

  int get total => outcomes.length;

  int get succeeded => outcomes.where((outcome) => outcome.result.ok).length;
}

/// Probes a sample of a provider's models with the stored API key.
abstract class ProviderProbeRunner {
  Future<ProviderProbeSummary> runProviderProbe({
    required ProviderInfo provider,
    required List<FreeModel> models,
    void Function(int done, int total)? onProgress,
  });
}

/// Probes up to half of a provider's models (capped at ten), highest score
/// first, one at a time.
///
/// The batch stops as soon as a probe is rate limited (`429`) so the remaining
/// models are not hammered while the provider is throttling requests.
class ProviderProbeService implements ProviderProbeRunner {
  ProviderProbeService({
    required ProbeRunner probeRunner,
    required Future<String> Function(String url) detailLoader,
    Future<Map<String, ModelDetail>> Function()? bundledDetails,
    String freellmBaseUrl = 'https://freellm.net',
  })  : _probeRunner = probeRunner,
        _detailLoader = detailLoader,
        _bundledDetails = bundledDetails,
        _freellmBaseUrl = freellmBaseUrl;

  static const int _maxModels = 10;

  final ProbeRunner _probeRunner;
  final Future<String> Function(String url) _detailLoader;
  final Future<Map<String, ModelDetail>> Function()? _bundledDetails;
  final String _freellmBaseUrl;

  @override
  Future<ProviderProbeSummary> runProviderProbe({
    required ProviderInfo provider,
    required List<FreeModel> models,
    void Function(int done, int total)? onProgress,
  }) async {
    final filtered = models
        .where((model) => model.providerSlug == provider.slug)
        .toList()
      ..sort(_compareModels);

    final half = (filtered.length / 2).ceil();
    final limit = half > _maxModels ? _maxModels : half;
    final selected = filtered.take(limit).toList();

    final outcomes = <ProviderProbeOutcome>[];
    var stoppedEarly = false;

    for (final model in selected) {
      final result = await _probeModel(model, provider);
      outcomes.add(ProviderProbeOutcome(model: model, result: result));
      onProgress?.call(outcomes.length, selected.length);

      if (result.httpStatus == 429) {
        stoppedEarly = true;
        break;
      }
    }

    return ProviderProbeSummary(
      providerSlug: provider.slug,
      outcomes: outcomes,
      stoppedEarly: stoppedEarly,
    );
  }

  Future<ProbeResult> _probeModel(
    FreeModel model,
    ProviderInfo provider,
  ) async {
    ModelDetail? detail;
    try {
      detail = await _resolveDetail(model, provider);
    } catch (error) {
      return ProbeResult(
        ok: false,
        message: StringsFa.detailFetchFailed,
        technicalDetail: error.runtimeType.toString(),
        latency: Duration.zero,
        stage: ProbeStage.detail,
      );
    }

    if (detail == null) {
      return const ProbeResult(
        ok: false,
        message: StringsFa.baseUrlMissing,
        latency: Duration.zero,
        stage: ProbeStage.detail,
      );
    }

    try {
      return await _probeRunner.runProbe(model, detail);
    } catch (error) {
      return ProbeResult(
        ok: false,
        message: StringsFa.probeUnknownError,
        technicalDetail: error.runtimeType.toString(),
        latency: Duration.zero,
        stage: ProbeStage.request,
      );
    }
  }

  /// Resolves the connection details for [model].
  ///
  /// Returns null when the model has no detail page and the provider has no
  /// base URL to fall back to.
  Future<ModelDetail?> _resolveDetail(
    FreeModel model,
    ProviderInfo provider,
  ) async {
    if (model.detailPath.isNotEmpty) {
      final bundled = await _bundledDetails?.call();
      final bundledDetail = bundled?[model.detailPath];
      if (bundledDetail != null) {
        // A user base-URL override must win over the bundled value.
        final providerBase = provider.baseUrl;
        if (providerBase != null &&
            providerBase.trim().isNotEmpty &&
            providerBase != bundledDetail.baseUrl) {
          return ModelDetail(
            modelId: bundledDetail.modelId,
            baseUrl: providerBase,
            apiFormat: bundledDetail.apiFormat,
          );
        }
        return bundledDetail;
      }

      final html = await _detailLoader('$_freellmBaseUrl${model.detailPath}');
      return ModelDetailSource.parse(html);
    }

    final baseUrl = provider.baseUrl;
    if (baseUrl == null || baseUrl.trim().isEmpty) {
      return null;
    }

    return ModelDetail(
      modelId: model.rowId,
      baseUrl: baseUrl,
      apiFormat: _inferredApiFormat(provider.slug),
    );
  }

  /// Best-effort API format when the freellm detail page is unavailable.
  static String _inferredApiFormat(String providerSlug) {
    switch (providerSlug) {
      case 'google-gemini':
        return 'Gemini generateContent';
      case 'cohere':
        return 'Cohere v2';
      default:
        return 'OpenAI Chat Completions';
    }
  }

  /// Highest score first, models without a score last, then by display name.
  static int _compareModels(FreeModel a, FreeModel b) {
    final scoreA = a.score;
    final scoreB = b.score;
    if (scoreA != scoreB) {
      if (scoreA == null) return 1;
      if (scoreB == null) return -1;
      return scoreB.compareTo(scoreA);
    }
    return a.displayName.compareTo(b.displayName);
  }
}
