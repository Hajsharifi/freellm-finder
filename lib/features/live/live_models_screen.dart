import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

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
      final result = await ref.read(allKeysProbeServiceProvider).run(
            // `effectiveProvidersProvider` already carries the user's base-URL
            // overrides, so they are not applied a second time here.
            providers: effective,
            catalog: snapshot?.models ?? const <FreeModel>[],
            onProgress: (progress) {
              if (mounted) setState(() => _progress = progress);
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
            ),
          );
        }
      }
      await db.replaceLiveModels(rows);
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

  @override
  Widget build(BuildContext context) {
    final stored =
        ref.watch(liveModelsProvider).valueOrNull ?? const <LiveModelRow>[];
    final providers = ref.watch(effectiveProvidersProvider);
    final providerNames = <String, String>{
      for (final provider in providers) provider.slug: provider.name,
    };

    final filtered = stored.where((row) {
      if (!row.ok) return false;
      if (_query.trim().isEmpty) return true;
      final haystack = '${row.modelId} ${providerNames[row.providerSlug] ?? ''}'
          .toLowerCase();
      return haystack.contains(_query.trim().toLowerCase());
    }).toList()
      ..sort((a, b) => b.codingRank.compareTo(a.codingRank));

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
                        return _LiveModelTile(
                          row: row,
                          providerName: providerNames[row.providerSlug] ??
                              row.providerSlug,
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
        .where((provider) =>
            provider.discovery.error == null &&
            provider.models.any((model) => !model.result.ok))
        .toList();
    final truncated = result.providers
        .where((provider) =>
            provider.discovery.error == null && provider.truncated)
        .toList();
    final rateLimited =
        result.providers.where((provider) => provider.stoppedEarly).toList();
    if (errors.isEmpty &&
        failures.isEmpty &&
        truncated.isEmpty &&
        rateLimited.isEmpty) {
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
    TextStyle? style(Color? color) => theme.textTheme.bodySmall?.copyWith(
          color: color,
        );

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
                      style:
                          style(foreground)?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                if (_isDnsError(provider.discovery.technicalDetail))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      StringsFa.dnsHint,
                      style: style(foreground)?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
              for (final provider in failures) ...[
                Text(
                  '${provider.provider.name}: '
                  '${StringsFa.probeFailedCount(provider.models.where((model) => !model.result.ok).length)}',
                  style: style(foreground)?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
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
                          style: style(foreground)
                              ?.copyWith(fontFamily: 'monospace'),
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
              for (final provider in rateLimited)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${provider.provider.name}: '
                    '${StringsFa.probeStoppedByRateLimit(provider.models.length)}',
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

class _LiveModelTile extends StatelessWidget {
  const _LiveModelTile({required this.row, required this.providerName});

  final LiveModelRow row;
  final String providerName;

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
                    '$providerName · ${formatLatency(Duration(milliseconds: row.latencyMs))}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              row.ok ? Icons.check_circle : Icons.cancel,
              color:
                  row.ok ? theme.colorScheme.primary : theme.colorScheme.error,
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
