import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/custom_provider_models.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';

/// Probes the models of a user-defined provider.
///
/// The production implementation is [CustomProviderProbeService]. Widget tests
/// override the provider with a fake so no network request is made.
abstract interface class CustomProviderProbeRunner {
  /// Probes up to ten models of [provider].
  Future<ProviderProbeSummary> run({
    required ProviderInfo provider,
    void Function(int done, int total)? onProgress,
  });
}

/// Probes the models of a user-defined provider.
///
/// The models are the ones the user typed by hand, or the ones discovered from
/// the provider's `/models` endpoint. At most [maxModels] models are probed,
/// one at a time, and the batch stops on a `429` so a throttling provider is
/// not hammered.
class CustomProviderProbeService implements CustomProviderProbeRunner {
  CustomProviderProbeService({
    required AppDatabase db,
    required KeyStore keys,
    required ModelDiscoveryService discovery,
    required ModelProbe probe,
    int minRedactionLength = defaultRedactionMinLength,
  })  : _db = db,
        _keys = keys,
        _discovery = discovery,
        _probe = probe,
        _minRedactionLength = minRedactionLength;

  /// The most models probed in one run.
  static const int maxModels = customProviderMaxModels;

  final AppDatabase _db;
  final KeyStore _keys;
  final ModelDiscoveryService _discovery;
  final ModelProbe _probe;

  /// The shortest token that is treated as a credential.
  final int _minRedactionLength;

  /// Probes up to [maxModels] models of [provider].
  ///
  /// Every outcome is recorded in the `Probes` table with the row ID
  /// `custom:<providerSlug>:<modelId>`. The stored API key is never included
  /// in the returned message, the technical detail or a recorded row.
  @override
  Future<ProviderProbeSummary> run({
    required ProviderInfo provider,
    void Function(int done, int total)? onProgress,
  }) async {
    final apiKey = await _keys.read(provider.slug);

    if (provider.requiresKey && (apiKey == null || apiKey.trim().isEmpty)) {
      return ProviderProbeSummary(
        providerSlug: provider.slug,
        outcomes: const <ProviderProbeOutcome>[],
        stoppedEarly: false,
        error: StringsFa.probeMissingKey,
      );
    }

    final auth = ProbeAuth.forProvider(provider, apiKey);

    final List<String> modelIds;
    if (provider.modelIds.isNotEmpty) {
      // A legacy row or an imported backup can still hold a duplicate; the
      // shared normalizer keeps every path to a single probe per model.
      modelIds = normalizeCustomModelIds(provider.modelIds);
    } else {
      final discovery = await _discovery.discover(provider, auth);
      if (!discovery.ok) {
        return ProviderProbeSummary(
          providerSlug: provider.slug,
          outcomes: const <ProviderProbeOutcome>[],
          stoppedEarly: false,
          error: discovery.error,
          technicalDetail: discovery.technicalDetail,
        );
      }
      modelIds = normalizeCustomModelIds(
        discovery.models.map((model) => model.id).toList(),
      );
    }

    final selected = modelIds.take(maxModels).toList();
    final outcomes = <ProviderProbeOutcome>[];
    var stoppedEarly = false;

    for (final modelId in selected) {
      final result = await _probeModel(provider, modelId, auth, apiKey);
      outcomes.add(
        ProviderProbeOutcome(
          model: customProviderModel(provider, modelId),
          result: result,
        ),
      );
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

  /// Probes one model and records the outcome.
  Future<ProbeResult> _probeModel(
    ProviderInfo provider,
    String modelId,
    ProbeAuth auth,
    String? apiKey,
  ) async {
    ProbeResult result;
    try {
      result = await _probe.probe(
        provider: provider,
        modelId: modelId,
        auth: auth,
      );
    } catch (error) {
      result = ProbeResult(
        ok: false,
        message: StringsFa.probeUnknownError,
        latency: Duration.zero,
        stage: ProbeStage.request,
        technicalDetail: error.runtimeType.toString(),
      );
    }

    final safeResult = ProbeResult(
      ok: result.ok,
      message: redactCredentials(
        result.message,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      latency: result.latency,
      stage: result.stage,
      httpStatus: result.httpStatus,
      endpoint: redactCredentialsNullable(
        result.endpoint,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      technicalDetail: redactCredentialsNullable(
        result.technicalDetail,
        apiKey: apiKey,
        minLength: _minRedactionLength,
      ),
      // The counters are numbers, so there is nothing to redact.
      usage: result.usage,
      errorKind: result.errorKind,
    );

    await _db.into(_db.probes).insert(
          ProbesCompanion.insert(
            rowId: customProviderProbeRowId(provider.slug, modelId),
            ok: safeResult.ok,
            message: safeResult.message,
            latencyMs: safeResult.latency.inMilliseconds,
            probedAt: DateTime.now(),
            stage: Value(safeResult.stage.name),
            technicalDetail: Value(safeResult.technicalDetail),
          ),
        );

    // A user-defined provider is a real provider too: its usage belongs in the
    // same report, under its own slug.
    await _db.recordUsageSample(
      providerSlug: provider.slug,
      probedAt: DateTime.now(),
      usage: safeResult.usage,
    );

    return safeResult;
  }
}
