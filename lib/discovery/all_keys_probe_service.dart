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
    this.probeOrder = 0,
  });

  final ProviderInfo provider;

  /// The model id the provider answered with.
  final String modelId;

  /// The outcome of the probe.
  final ProbeResult result;

  /// The rank of the model family.
  final CodingRank rank;

  /// The position of this model in the run, one-based.
  ///
  /// Providers run in parallel, so this is the completion order: the first
  /// answered model is the one with the smallest order. Zero when the order
  /// is unknown (a result assembled by hand).
  final int probeOrder;
}

/// Why a provider batch stopped before every selected model was probed.
enum ProbeStopReason {
  /// The provider answered `429`; probing more would hammer a throttled key.
  rateLimit,

  /// The provider stopped answering (timeouts / connection failures), so
  /// the remaining models would only repeat the same wait.
  unreachable,
}

/// Discovery + probe outcome for one provider.
class ProviderDiscoveryResult {
  const ProviderDiscoveryResult({
    required this.provider,
    required this.discovery,
    required this.models,
    this.stopReason,
    this.availableModelCount = 0,
    this.selectedModelCount = 0,
    this.truncated = false,
  });

  final ProviderInfo provider;
  final DiscoveryResult discovery;

  /// Every model that was probed, with its outcome.
  ///
  /// The failed ones are the models the user has to look at, so the UI reads
  /// them from here instead of keeping a second copy of the outcome.
  final List<LiveModelResult> models;

  /// Why the batch stopped early, or `null` when every selected model was
  /// probed. The UI names this reason, so a network stop must not be
  /// reported as a rate limit.
  final ProbeStopReason? stopReason;

  /// Whether the batch stopped before every selected model was probed.
  bool get stoppedEarly => stopReason != null;

  /// How many models the provider offered before the batch cap.
  final int availableModelCount;

  /// How many models the batch cap selected for the probe.
  final int selectedModelCount;

  /// Whether the batch cap cut the model list short.
  final bool truncated;
}

/// Aggregated result of testing every saved key.
class AllKeysResult {
  const AllKeysResult({
    required this.providers,
    required this.liveModels,
    this.firstAnswered,
  });

  final List<ProviderDiscoveryResult> providers;

  /// Live models across all providers, sorted by coding rank (best first).
  final List<LiveModelResult> liveModels;

  /// The first model that answered in the run, or `null` when none did.
  ///
  /// The live list is sorted by rank afterwards, so the pick is captured
  /// before the sort: the user's start-now choice is the first answer, not the
  /// best score.
  final LiveModelResult? firstAnswered;
}

/// Discovers and probes every model for every provider with a saved key.
///
/// Providers run in parallel (bounded by [providerConcurrency]) because with
/// dozens of saved keys a serial run keeps the user waiting for every slow or
/// unreachable provider in turn. Models inside one provider stay serial, so a
/// provider never sees a burst from this app and a `429` still stops its
/// batch. Models are probed best-ranked first, so the first answer is a good
/// one and the custom-provider cap keeps the strongest models.
class AllKeysProbeService {
  AllKeysProbeService({
    required ModelDiscoveryService discovery,
    required ModelProbe probe,
    required KeyStore keys,
    this.providerConcurrency = 6,
    this.modelGap = const Duration(milliseconds: 700),
    this.rateLimitRetryWait = const Duration(seconds: 6),
  }) : _discovery = discovery,
       _probe = probe,
       _keys = keys;

  final ModelDiscoveryService _discovery;
  final ModelProbe _probe;
  final KeyStore _keys;

  /// How many providers are discovered/probed at the same time.
  final int providerConcurrency;

  /// Pause between two models of the same provider. Free tiers allow only a
  /// few requests per minute per key, so back-to-back probes earn 429s even
  /// when the key is fine.
  final Duration modelGap;

  /// Base wait before retrying after a 429. Each further 429 doubles the
  /// wait (capped at [maxRateLimitWait]) and doubles the gap between this
  /// provider's remaining models (capped at [maxModelGap]), so a throttled
  /// provider is automatically probed more and more gently. After
  /// [maxRateLimitRetries] retries the provider batch stops rate-limited.
  final Duration rateLimitRetryWait;

  static const int maxRateLimitRetries = 3;
  static const Duration maxRateLimitWait = Duration(seconds: 60);
  static const Duration maxModelGap = Duration(seconds: 30);

  /// Consecutive unreachable answers after which a provider batch stops.
  ///
  /// A provider that times out or refuses the connection three models in a
  /// row is unreachable from this network; probing its remaining models only
  /// repeats the same wait. The batch stops with
  /// [ProbeStopReason.unreachable], so the UI can tell it apart from a
  /// rate-limit stop.
  static const int unreachableStreakLimit = 3;

  Future<AllKeysResult> run({
    required List<ProviderInfo> providers,
    required List<FreeModel> catalog,
    void Function(AllKeysProgress progress)? onProgress,
    void Function(AllKeysResult partial)? onPartialResult,
    bool Function()? isCancelled,

    /// When set, only the provider with this slug is tested.
    ///
    /// The single-provider test passes the full provider list plus this
    /// filter, so no other key is even read, let alone probed.
    String? onlyProviderSlug,

    /// Called with every model result as soon as it arrives, so a screen can
    /// show live status progressively instead of waiting for the whole run.
    void Function(LiveModelResult model)? onModelResult,
  }) async {
    final scoped = onlyProviderSlug == null
        ? providers
        : providers
              .where((provider) => provider.slug == onlyProviderSlug)
              .toList();

    final keysBySlug = <String, String>{};
    for (final provider in scoped) {
      final key = await _keys.read(provider.slug);
      if (key != null && key.trim().isNotEmpty) {
        keysBySlug[provider.slug] = key.trim();
      }
    }

    // A provider that needs no key is tested even without a stored one.
    final withKeys = scoped
        .where(
          (provider) =>
              keysBySlug.containsKey(provider.slug) || !provider.requiresKey,
        )
        .toList();

    // Results keep the input provider order no matter which provider
    // finishes first, so the report is stable between runs.
    final providerResults = List<ProviderDiscoveryResult?>.filled(
      withKeys.length,
      null,
    );
    final live = <LiveModelResult>[];
    var probedCount = 0;
    var nextProvider = 0;

    AllKeysResult snapshot() {
      final done = providerResults.whereType<ProviderDiscoveryResult>();
      final sortedLive = List<LiveModelResult>.of(live)
        ..sort((a, b) => b.rank.score.compareTo(a.rank.score));
      return AllKeysResult(
        providers: done.toList(),
        liveModels: sortedLive,
        firstAnswered: live.isEmpty ? null : live.first,
      );
    }

    Future<void> runProvider(int p) async {
      final provider = withKeys[p];
      final auth = ProbeAuth.forProvider(provider, keysBySlug[provider.slug]);

      // The discovery service is the single place that decides which models a
      // provider offers: a custom provider with a hand-written list is
      // answered without a request, every other provider is asked.
      final discovery = await _discovery.discover(provider, auth);
      final offered = uniqueDiscoveredModels(discovery.models);

      // Best-ranked first: the first answer is the auto-pick, and the
      // custom-provider cap then keeps the strongest models instead of
      // whichever ten the provider happened to list first.
      final ranked =
          offered
              .map(
                (model) => (
                  model: model,
                  rank: rankModel(
                    model.id,
                    catalogScore: catalogScoreFor(model.id, catalog),
                  ),
                ),
              )
              .toList()
            ..sort((a, b) => b.rank.score.compareTo(a.rank.score));

      // A custom provider may expose hundreds of models, so its batch is
      // capped just like the single-provider custom test.
      final selected = provider.isCustom
          ? ranked.take(customProviderMaxModels).toList()
          : ranked;

      final models = <LiveModelResult>[];
      ProbeStopReason? stopReason;
      var unreachableStreak = 0;
      var currentGap = modelGap;

      for (var m = 0; m < selected.length; m++) {
        if (isCancelled?.call() ?? false) break;
        final discovered = selected[m].model;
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

        var result = await _probe.probe(
          provider: provider,
          modelId: discovered.id,
          auth: auth,
        );
        var retries = 0;
        while (result.httpStatus == 429 &&
            retries < maxRateLimitRetries &&
            !(isCancelled?.call() ?? false)) {
          retries++;
          // Adaptive backoff: wait longer each time and permanently widen
          // this provider's model gap, then retry the same model.
          var wait = rateLimitRetryWait * (1 << (retries - 1));
          if (wait > maxRateLimitWait) wait = maxRateLimitWait;
          currentGap = currentGap * 2;
          if (currentGap > maxModelGap) currentGap = maxModelGap;
          await Future<void>.delayed(wait);
          if (isCancelled?.call() ?? false) break;
          result = await _probe.probe(
            provider: provider,
            modelId: discovered.id,
            auth: auth,
          );
        }
        probedCount++;
        final liveModel = LiveModelResult(
          provider: provider,
          modelId: discovered.id,
          result: result,
          rank: selected[m].rank,
          // The order of completion is what the auto-pick is built from: the
          // first model that answered is the one the user can start with.
          probeOrder: probedCount,
        );
        models.add(liveModel);
        if (result.ok) live.add(liveModel);
        onModelResult?.call(liveModel);

        if (result.httpStatus == 429) {
          stopReason = ProbeStopReason.rateLimit;
          break;
        }

        if (_isUnreachable(result)) {
          unreachableStreak++;
          if (unreachableStreak >= unreachableStreakLimit) {
            stopReason = ProbeStopReason.unreachable;
            break;
          }
        } else {
          unreachableStreak = 0;
        }
        if (m + 1 < selected.length) {
          await Future<void>.delayed(currentGap);
        }
      }

      providerResults[p] = ProviderDiscoveryResult(
        provider: provider,
        discovery: discovery,
        models: models,
        stopReason: stopReason,
        availableModelCount: offered.length,
        selectedModelCount: selected.length,
        truncated: offered.length > selected.length,
      );
      onPartialResult?.call(snapshot());
    }

    Future<void> worker() async {
      while (nextProvider < withKeys.length) {
        if (isCancelled?.call() ?? false) return;
        final p = nextProvider++;
        await runProvider(p);
      }
    }

    final workers = providerConcurrency < 1 ? 1 : providerConcurrency;
    await Future.wait([
      for (var i = 0; i < workers && i < withKeys.length; i++) worker(),
    ]);

    return snapshot();
  }

  /// Whether [result] means the provider could not be reached at all, as
  /// opposed to answering with an error about the key or the model.
  static bool _isUnreachable(ProbeResult result) {
    return !result.ok && result.httpStatus == null && result.errorKind != null;
  }
}

/// Removes duplicate model IDs while keeping the order of first appearance.
///
/// The IDs are trimmed as well: a provider that answers with a padded ID
/// would otherwise be probed under a name that never matches the one the user
/// sees. The first of two identical IDs is the one that is kept, so the
/// display name the user sees belongs to the model that was probed.
List<DiscoveredModel> uniqueDiscoveredModels(List<DiscoveredModel> models) {
  final seen = <String>{};
  final unique = <DiscoveredModel>[];
  for (final model in models) {
    final id = model.id.trim();
    if (id.isEmpty) continue;
    if (!seen.add(id)) continue;
    unique.add(
      model.id == id
          ? model
          : DiscoveredModel(id: id, displayName: model.displayName),
    );
  }
  return unique;
}
