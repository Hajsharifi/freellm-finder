import 'package:freellm_finder/data/custom_provider_models.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/coding_rank.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

/// Progress of an all-keys run.
class AllKeysProgress {
  const AllKeysProgress({
    required this.providerIndex,
    required this.providerCount,
    required this.providerName,
    required this.modelIndex,
    required this.modelCount,
    required this.modelId,
  });

  final int providerIndex;
  final int providerCount;
  final String providerName;
  final int modelIndex;
  final int modelCount;
  final String modelId;
}

/// A discovered model and its probe result.
class LiveModelResult {
  const LiveModelResult({
    required this.provider,
    required this.modelId,
    required this.result,
    required this.rank,
  });

  final ProviderInfo provider;
  final String modelId;
  final ProbeResult result;
  final CodingRank rank;
}

/// Discovery + probe outcome for one provider.
class ProviderDiscoveryResult {
  const ProviderDiscoveryResult({
    required this.provider,
    required this.discovery,
    required this.models,
    required this.stoppedEarly,
  });

  final ProviderInfo provider;
  final DiscoveryResult discovery;
  final List<LiveModelResult> models;
  final bool stoppedEarly;
}

/// Aggregated result of testing every saved key.
class AllKeysResult {
  const AllKeysResult({required this.providers, required this.liveModels});

  final List<ProviderDiscoveryResult> providers;

  /// Live models across all providers, sorted by coding rank (best first).
  final List<LiveModelResult> liveModels;
}

/// Discovers and probes every model for every provider with a saved key.
class AllKeysProbeService {
  AllKeysProbeService({
    required ModelDiscoveryService discovery,
    required ModelProbe probe,
    required KeyStore keys,
  })  : _discovery = discovery,
        _probe = probe,
        _keys = keys;

  final ModelDiscoveryService _discovery;
  final ModelProbe _probe;
  final KeyStore _keys;

  Future<AllKeysResult> run({
    required List<ProviderInfo> providers,
    required List<FreeModel> catalog,
    void Function(AllKeysProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final keysBySlug = <String, String>{};
    for (final provider in providers) {
      final key = await _keys.read(provider.slug);
      if (key != null && key.trim().isNotEmpty) {
        keysBySlug[provider.slug] = key.trim();
      }
    }

    // A provider that needs no key is tested even without a stored one.
    final withKeys = providers
        .where(
          (provider) =>
              keysBySlug.containsKey(provider.slug) || !provider.requiresKey,
        )
        .toList();

    final providerResults = <ProviderDiscoveryResult>[];
    final live = <LiveModelResult>[];

    for (var p = 0; p < withKeys.length; p++) {
      if (isCancelled?.call() ?? false) break;
      final provider = withKeys[p];
      final auth = ProbeAuth.forProvider(provider, keysBySlug[provider.slug]);

      // A custom provider with hand-written models is probed on exactly those
      // models; only an empty list needs the discovery call.
      final DiscoveryResult discovery;
      final List<DiscoveredModel> discoveredModels;
      if (provider.isCustom && provider.modelIds.isNotEmpty) {
        discovery = const DiscoveryResult(models: <DiscoveredModel>[]);
        discoveredModels =
            provider.modelIds.map((id) => DiscoveredModel(id: id)).toList();
      } else {
        discovery = await _discovery.discover(provider, auth);
        discoveredModels = discovery.models;
      }

      // A custom provider may expose hundreds of models, so its batch is
      // capped just like the single-provider custom test.
      final selected = provider.isCustom
          ? discoveredModels.take(customProviderMaxModels).toList()
          : discoveredModels;

      final models = <LiveModelResult>[];
      var stoppedEarly = false;

      for (var m = 0; m < selected.length; m++) {
        if (isCancelled?.call() ?? false) break;
        final discovered = selected[m];
        onProgress?.call(
          AllKeysProgress(
            providerIndex: p,
            providerCount: withKeys.length,
            providerName: provider.name,
            modelIndex: m,
            modelCount: selected.length,
            modelId: discovered.id,
          ),
        );

        final result = await _probe.probe(
          provider: provider,
          modelId: discovered.id,
          auth: auth,
        );
        final rank = rankModel(
          discovered.id,
          catalogScore: catalogScoreFor(discovered.id, catalog),
        );
        final liveModel = LiveModelResult(
          provider: provider,
          modelId: discovered.id,
          result: result,
          rank: rank,
        );
        models.add(liveModel);
        if (result.ok) live.add(liveModel);

        if (result.httpStatus == 429) {
          stoppedEarly = true;
          break;
        }
      }

      providerResults.add(
        ProviderDiscoveryResult(
          provider: provider,
          discovery: discovery,
          models: models,
          stoppedEarly: stoppedEarly,
        ),
      );
    }

    live.sort((a, b) => b.rank.score.compareTo(a.rank.score));
    return AllKeysResult(providers: providerResults, liveModels: live);
  }
}
