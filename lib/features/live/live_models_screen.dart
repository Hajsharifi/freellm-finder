import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:drift/drift.dart' show Value;

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/discovery/live_ranking.dart';
import 'package:freellm_finder/discovery/model_stability.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/config_export.dart';
import 'package:freellm_finder/utils/fa_digits.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// Whether [model] is the first model that answered in the run.
bool _isAutoPickRow(LiveModelResult? firstAnswered, LiveModelResult model) {
  if (firstAnswered == null) return false;
  return firstAnswered.provider.slug == model.provider.slug &&
      firstAnswered.modelId == model.modelId;
}

/// Discovers and ranks the models every saved key can actually use.
class LiveModelsScreen extends ConsumerStatefulWidget {
  const LiveModelsScreen({super.key, this.autoRun = false});

  /// Starts the all-keys run as soon as the page opens.
  ///
  /// The home screen sends the user here with `?run=1`, so the run starts
  /// without a second tap.
  final bool autoRun;

  @override
  ConsumerState<LiveModelsScreen> createState() => _LiveModelsScreenState();
}

class _LiveModelsScreenState extends ConsumerState<LiveModelsScreen> {
  final TextEditingController _search = TextEditingController();
  bool _running = false;
  bool _cancelRequested = false;
  AllKeysProgress? _progress;
  AllKeysResult? _result;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _scheduleAutoRun();
  }

  @override
  void didUpdateWidget(covariant LiveModelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoRun && !oldWidget.autoRun) _scheduleAutoRun();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Starts the run after the first frame, so the page is on screen before
  /// its progress indicator appears.
  void _scheduleAutoRun() {
    if (!widget.autoRun || _running) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run();
    });
  }

  Future<void> _run() async {
    if (_running) return;
    final snapshot = ref.read(catalogProvider).valueOrNull;
    final effective = ref.read(effectiveProvidersProvider);
    if (snapshot == null && effective.isEmpty) return;

    setState(() {
      _running = true;
      _cancelRequested = false;
      _progress = null;
      _result = null;
      _error = null;
    });

    try {
      final result = await ref
          .read(allKeysProbeServiceProvider)
          .run(
            // `effectiveProvidersProvider` already carries the user's base-URL
            // overrides, so they are not applied a second time here.
            providers: effective,
            catalog: snapshot?.models ?? const <FreeModel>[],
            onProgress: (progress) {
              if (mounted) setState(() => _progress = progress);
            },
            // Providers finish out of order now; show each one as it lands
            // instead of keeping the user on a spinner until the slowest
            // provider answers.
            onPartialResult: (partial) {
              if (mounted) setState(() => _result = partial);
            },
            isCancelled: () => _cancelRequested,
          );

      final db = ref.read(databaseProvider);
      final rows = <LiveModelsCompanion>[];
      for (final providerResult in result.providers) {
        for (final model in providerResult.models) {
          rows.add(
            LiveModelsCompanion.insert(
              providerSlug: model.provider.slug,
              modelId: model.modelId,
              ok: model.result.ok,
              latencyMs: model.result.latency.inMilliseconds,
              probedAt: DateTime.now(),
              codingRank: model.rank.score,
              rankSource: model.rank.source,
              // The first answer of the run keeps its order, so the pick
              // survives the restart and the next run can be compared with it.
              pickOrder: Value(
                _isAutoPickRow(result.firstAnswered, model) ? 1 : null,
              ),
            ),
          );
        }
      }
      await db.replaceLiveModels(rows);
      // The snapshot above is replaced every run; the history appends, so
      // stability over recent days and model-death notices have data.
      await db.recordLiveProbeHistory([
        for (final providerResult in result.providers)
          for (final model in providerResult.models)
            LiveProbeHistoryCompanion.insert(
              providerSlug: model.provider.slug,
              modelId: model.modelId,
              ok: model.result.ok,
              latencyMs: model.result.latency.inMilliseconds,
              errorKind: Value(historyErrorKind(model.result)),
              probedAt: DateTime.now(),
            ),
      ]);
      // The home dashboard counts the models that answered; the run just
      // changed that number.
      ref.invalidate(liveModelCountProvider);

      if (!mounted) return;
      setState(() {
        _running = false;
        _result = result;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = error.toString();
      });
    }
  }

  void _cancel() {
    setState(() => _cancelRequested = true);
  }

  /// The models of a run as the ranking sees them.
  List<LiveCandidate> _candidates(AllKeysResult result) {
    return [
      for (final provider in result.providers)
        for (final model in provider.models)
          if (model.result.ok)
            candidateFromOutcome(
              providerSlug: provider.provider.slug,
              providerName: provider.provider.name,
              modelId: model.modelId,
              result: model.result,
              codingRank: model.rank.score,
            ),
    ];
  }

  /// One live model as the ranking sees it.
  LiveCandidate _candidateOf(AllKeysResult result, LiveModelResult model) {
    return candidateFromOutcome(
      providerSlug: model.provider.slug,
      providerName: model.provider.name,
      modelId: model.modelId,
      result: model.result,
      codingRank: model.rank.score,
    );
  }

  /// Copies the tool configuration of a live model.
  ///
  /// The provider that answered for the model is the one whose base URL works,
  /// so the copied configuration points at that provider and carries the key
  /// placeholder only.
  Future<void> _copyLiveConfig({
    required LiveModelRow row,
    required String providerName,
  }) async {
    final provider = _providerOf(row.providerSlug);
    if (provider == null) return;
    final config = toolConfigForLiveModel(
      providerName: providerName,
      providerSlug: provider.slug,
      modelId: row.modelId,
      baseUrl: provider.baseUrl ?? '',
      apiFormat: provider.apiFormat ?? '',
      verifiedProtocols: provider.verifiedProtocols,
    );
    if (config.baseUrl.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: config.toJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(StringsFa.configCopied)));
  }

  ProviderInfo? _providerOf(String slug) {
    for (final provider in ref.read(effectiveProvidersProvider)) {
      if (provider.slug == slug) return provider;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final stored =
        ref.watch(liveModelsProvider).valueOrNull ?? const <LiveModelRow>[];
    final providers = ref.watch(effectiveProvidersProvider);
    final stability = ref.watch(modelStabilityProvider);
    final providerNames = <String, String>{
      for (final provider in providers) provider.slug: provider.name,
    };

    // The keys are numbered in the order the run tests them, so the model
    // list can say which key answered. A user with three providers has three
    // keys, and "OpenRouter" alone does not tell them which one worked.
    final keyNumbers = <String, int>{};
    for (final provider in providers) {
      if (!provider.requiresKey) continue;
      keyNumbers[provider.slug] = keyNumbers.length + 1;
    }

    final filtered = stored.where((row) {
      if (!row.ok) return false;
      if (_query.trim().isEmpty) return true;
      final haystack = '${row.modelId} ${providerNames[row.providerSlug] ?? ''}'
          .toLowerCase();
      return haystack.contains(_query.trim().toLowerCase());
    }).toList()..sort((a, b) => b.codingRank.compareTo(a.codingRank));

    // The run carries the catalogue, so its ranking sees every signal: the
    // family rank, the catalogue score and the latency the model answered
    // with. Without a run the page falls back to the stored rows.
    final bestFromRun = _result == null
        ? null
        : bestLiveModel(_candidates(_result!));
    final autoPick = _result?.firstAnswered;

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.liveModels)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _running
                ? _ProgressCard(progress: _progress, onCancel: _cancel)
                : FilledButton.icon(
                    onPressed: _run,
                    icon: const Icon(Icons.bolt),
                    label: const Text(StringsFa.testAllKeys),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: StringsFa.searchHint,
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          // The report of the run and the model list share one scroll view:
          // whatever the report needs, the list is pushed down instead of
          // overflowing the column. Nothing can grow past the screen here.
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (_error != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                if (_result != null)
                  SliverToBoxAdapter(child: _ProviderErrors(result: _result!)),
                if (bestFromRun != null || autoPick != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: _BestLiveCard(
                        best: bestFromRun,
                        autoPick: autoPick == null
                            ? null
                            : _candidateOf(_result!, autoPick),
                      ),
                    ),
                  ),
                if (filtered.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final row = filtered[index];
                        final isPick =
                            autoPick != null &&
                            autoPick.provider.slug == row.providerSlug &&
                            autoPick.modelId == row.modelId;
                        final keyNumber = keyNumbers[row.providerSlug];
                        return _LiveModelTile(
                          row: row,
                          providerName:
                              providerNames[row.providerSlug] ??
                              row.providerSlug,
                          keyBadge: keyNumber == null
                              ? null
                              : faDigits('$keyNumber'),
                          isAutoPick: isPick,
                          stability: stability[
                              '${row.providerSlug}:${row.modelId}'],
                          onCopyConfig: () => _copyLiveConfig(
                            row: row,
                            providerName:
                                providerNames[row.providerSlug] ??
                                row.providerSlug,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.progress, required this.onCancel});

  final AllKeysProgress? progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = progress;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p == null
                  ? StringsFa.testingAllKeys
                  : '${StringsFa.testingProvider} ${p.providerName} — '
                        '${p.modelIndex + 1}/${p.modelCount}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onCancel,
                child: const Text(StringsFa.cancel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderErrors extends StatelessWidget {
  const _ProviderErrors({required this.result});

  final AllKeysResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errors = result.providers
        .where((provider) => provider.discovery.error != null)
        .toList();
    final failures = result.providers
        .where(
          (provider) =>
              provider.discovery.error == null &&
              provider.models.any((model) => !model.result.ok),
        )
        .toList();
    final truncated = result.providers
        .where(
          (provider) => provider.discovery.error == null && provider.truncated,
        )
        .toList();
    final stoppedEarly = result.providers
        .where((provider) => provider.stoppedEarly)
        .toList();
    if (errors.isEmpty &&
        failures.isEmpty &&
        truncated.isEmpty &&
        stoppedEarly.isEmpty) {
      return const SizedBox.shrink();
    }

    // A truncation or a rate limit is a note, not a failure: the card only
    // turns red when a provider actually failed.
    final hasFailure = errors.isNotEmpty || failures.isNotEmpty;
    final background = hasFailure
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.secondaryContainer;
    final foreground = hasFailure
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onSecondaryContainer;
    TextStyle? style(Color? color) =>
        theme.textTheme.bodySmall?.copyWith(color: color);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        key: const ValueKey('provider-report'),
        color: background,
        child: Padding(
          padding: const EdgeInsets.all(12),
          // The report is content of the page's scroll view. A catalogue
          // provider is not capped, so the failure list can be long: it
          // scrolls with the page instead of hiding in a box of its own,
          // which would swallow the gesture and leave the model list below
          // out of reach.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final provider in errors) ...[
                Text(
                  '${provider.provider.name}: ${provider.discovery.error}',
                  style: style(foreground),
                ),
                if (provider.discovery.technicalDetail != null &&
                    provider.discovery.technicalDetail!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 6),
                    child: Text(
                      provider.discovery.technicalDetail!,
                      style: style(
                        foreground,
                      )?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                if (_isDnsError(provider.discovery.technicalDetail))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      StringsFa.dnsHint,
                      style: style(
                        foreground,
                      )?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
              for (final provider in failures) ...[
                Text(
                  '${provider.provider.name}: '
                  '${StringsFa.probeFailedCount(provider.models.where((model) => !model.result.ok).length)}',
                  style: style(
                    foreground,
                  )?.copyWith(fontWeight: FontWeight.w600),
                ),
                // Every failed model is named, with the reason it failed:
                // the user has to know which model to drop and which key to
                // fix. The reason stays right under its model, so the two
                // cannot be mixed up.
                for (final model in provider.models)
                  if (!model.result.ok) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• ${model.modelId}: ${model.result.message}'
                        '${_statusSuffix(model.result.httpStatus)}',
                        style: style(foreground),
                      ),
                    ),
                    if (model.result.technicalDetail != null &&
                        model.result.technicalDetail!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 6),
                        child: Text(
                          model.result.technicalDetail!,
                          style: style(
                            foreground,
                          )?.copyWith(fontFamily: 'monospace'),
                        ),
                      ),
                  ],
              ],
              for (final provider in truncated)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${provider.provider.name}: '
                    '${StringsFa.probeTruncated(provider.selectedModelCount, provider.availableModelCount)}',
                    style: style(foreground),
                  ),
                ),
              for (final provider in stoppedEarly)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${provider.provider.name}: '
                    '${switch (provider.stopReason) {
                      ProbeStopReason.unreachable =>
                        StringsFa.probeStoppedUnreachable(
                          provider.models.length,
                        ),
                      _ => StringsFa.probeStoppedByRateLimit(
                        provider.models.length,
                      ),
                    }}',
                    style: style(foreground),
                  ),
                ),
              if (errors.any(
                (provider) => _isDnsError(provider.discovery.technicalDetail),
              ))
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => context.push('/diagnostics'),
                    icon: const Icon(Icons.network_check, size: 18),
                    label: const Text(StringsFa.networkDiagnostics),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The HTTP status of a failed probe, when there is one.
  static String _statusSuffix(int? status) =>
      status == null ? '' : ' (HTTP $status)';
}

/// The card that names the model to start with.
///
/// Two different answers live here because they answer two different questions:
/// [best] is the model that looks best on paper, [autoPick] is the model the
/// user can start using right now. When they are the same model, one row says
/// so.
class _BestLiveCard extends StatelessWidget {
  const _BestLiveCard({required this.best, required this.autoPick});

  final LiveCandidate? best;
  final LiveCandidate? autoPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final best = this.best;
    if (best == null) {
      return Card(
        child: ListTile(
          leading: Icon(
            Icons.info_outline,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          title: const Text(StringsFa.noLiveModels),
        ),
      );
    }

    final pick = autoPick;
    final isPick = pick != null && pick.rowId == best.rowId;

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              StringsFa.bestLiveModel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${best.providerName} / ${best.modelId}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${StringsFa.bestLiveModelHint} · ${formatLatency(best.latency)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            if (pick != null && !isPick) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.bolt, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${StringsFa.autoPick}: ${pick.providerName} / '
                      '${pick.modelId} — ${StringsFa.autoPickHint}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
            if (isPick) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.bolt, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${StringsFa.autoPick} — ${StringsFa.autoPickHint}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveModelTile extends StatelessWidget {
  const _LiveModelTile({
    required this.row,
    required this.providerName,
    this.keyBadge,
    this.isAutoPick = false,
    this.stability,
    required this.onCopyConfig,
  });

  final LiveModelRow row;
  final String providerName;

  /// The number of the key that answered, or `null` when the provider needs
  /// no key at all.
  final String? keyBadge;

  /// Whether this model is the first one that answered in the last run.
  final bool isAutoPick;

  /// Stability over the last 7 days, when history exists.
  final StabilityStats? stability;
  final VoidCallback onCopyConfig;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${row.codingRank}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.modelId,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${keyBadge == null ? '' : '$keyBadge · '}$providerName · '
                    '${formatLatency(Duration(milliseconds: row.latencyMs))}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (stability?.stability != null)
                    Text(
                      faDigits(
                        StringsFa.stabilityLine(
                          (stability!.stability! * 100).round(),
                          stability!.avgLatencyMs,
                        ),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (isAutoPick) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt,
                            size: 14,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            StringsFa.autoPick,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: StringsFa.copyConfig,
              onPressed: onCopyConfig,
              icon: const Icon(Icons.copy, size: 18),
            ),
            Icon(
              row.ok ? Icons.check_circle : Icons.cancel,
              color: row.ok
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        // The empty state sits below the report, which can leave it very
        // little room. It is content of the page's scroll view, so the page
        // scrolls it into view instead of the empty state scrolling itself.
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bolt_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.liveModelsEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              StringsFa.liveModelsEmptyHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

bool _isDnsError(String? detail) {
  if (detail == null) return false;
  final lower = detail.toLowerCase();
  return lower.contains('failed host lookup') ||
      lower.contains('connectionerror');
}
