import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/fa_digits.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// Tests one provider with its saved key and shows which models are live.
///
/// This is the scoped version of the all-keys run: the same discovery and
/// probe logic, but only this provider is read or probed, results appear as
/// they arrive, and the stored results of the other providers stay intact.
class SingleProviderTestScreen extends ConsumerStatefulWidget {
  const SingleProviderTestScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<SingleProviderTestScreen> createState() =>
      _SingleProviderTestScreenState();
}

class _SingleProviderTestScreenState
    extends ConsumerState<SingleProviderTestScreen> {
  bool _running = false;
  bool _cancelRequested = false;
  bool _started = false;
  AllKeysProgress? _progress;
  final List<LiveModelResult> _models = <LiveModelResult>[];
  ProviderDiscoveryResult? _providerResult;
  String? _error;

  ProviderInfo? get _provider {
    for (final provider in ref.read(effectiveProvidersProvider)) {
      if (provider.slug == widget.slug) return provider;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
  }

  Future<void> _maybeStart() async {
    if (_started || !mounted) return;
    final provider = _provider;
    if (provider == null) return;
    if (provider.requiresKey) {
      final saved = await ref.read(savedKeysProvider.future);
      if (!saved.contains(provider.slug)) return;
    }
    _started = true;
    await _run();
  }

  Future<void> _run() async {
    if (_running) return;
    final provider = _provider;
    if (provider == null) return;
    final snapshot = ref.read(catalogProvider).valueOrNull;

    setState(() {
      _running = true;
      _cancelRequested = false;
      _progress = null;
      _models.clear();
      _providerResult = null;
      _error = null;
    });

    try {
      final result = await ref
          .read(allKeysProbeServiceProvider)
          .run(
            providers: ref.read(effectiveProvidersProvider),
            catalog: snapshot?.models ?? const <FreeModel>[],
            onlyProviderSlug: provider.slug,
            onProgress: (progress) {
              if (mounted) setState(() => _progress = progress);
            },
            onModelResult: (model) {
              if (mounted) setState(() => _models.add(model));
            },
            isCancelled: () => _cancelRequested,
          );

      final providerResult = result.providers.isEmpty
          ? null
          : result.providers.first;

      // A cancelled run keeps the previous stored results: a partial list
      // must not erase what the last complete test of this provider found.
      if (!_cancelRequested && providerResult != null) {
        final rows = <LiveModelsCompanion>[
          for (final model in providerResult.models)
            LiveModelsCompanion.insert(
              providerSlug: model.provider.slug,
              modelId: model.modelId,
              ok: model.result.ok,
              latencyMs: model.result.latency.inMilliseconds,
              probedAt: DateTime.now(),
              codingRank: model.rank.score,
              rankSource: model.rank.source,
            ),
        ];
        await ref
            .read(databaseProvider)
            .replaceLiveModelsForProvider(provider.slug, rows);
        await ref.read(databaseProvider).recordLiveProbeHistory([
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
        ref.invalidate(liveModelCountProvider);
      }

      if (!mounted) return;
      setState(() {
        _running = false;
        _providerResult = providerResult;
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
    final provider = _provider;
    final savedKeys = ref.watch(savedKeysProvider).valueOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          provider == null
              ? StringsFa.singleProviderTestTitle
              : '${StringsFa.singleProviderTestTitle} — ${provider.name}',
        ),
      ),
      body: provider == null
          ? const Center(child: Text(StringsFa.singleProviderNotFound))
          : _buildBody(context, theme, provider, savedKeys),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    ProviderInfo provider,
    Set<String>? savedKeys,
  ) {
    final needsKey =
        provider.requiresKey &&
        savedKeys != null &&
        !savedKeys.contains(provider.slug);

    if (needsKey && !_running && _models.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.vpn_key_off_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.singleProviderNoKey,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push('/keys'),
              icon: const Icon(Icons.vpn_key_outlined),
              label: const Text(StringsFa.singleProviderAddKey),
            ),
          ],
        ),
      );
    }

    final liveCount = _models.where((model) => model.result.ok).length;
    final discoveryError = _providerResult?.discovery.error;
    final stoppedEarly = _providerResult?.stoppedEarly ?? false;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StringsFa.singleProviderTestHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    faDigits(
                      StringsFa.singleProviderSummary(
                        liveCount,
                        _models.length,
                      ),
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_running) ...[
                    const SizedBox(height: 8),
                    Text(
                      _progress == null
                          ? StringsFa.testingAllKeys
                          : faDigits(
                              '${StringsFa.testingProvider} '
                              '${_progress!.modelIndex + 1}/'
                              '${_progress!.modelCount} — '
                              '${_progress!.modelId}',
                            ),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ],
                  if (_cancelRequested && !_running) ...[
                    const SizedBox(height: 8),
                    Text(
                      StringsFa.singleProviderCancelled,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (stoppedEarly) ...[
                    const SizedBox(height: 8),
                    Text(
                      faDigits(
                        StringsFa.probeStoppedByRateLimit(_models.length),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (discoveryError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      discoveryError,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _running
                        ? TextButton.icon(
                            onPressed: _cancelRequested ? null : _cancel,
                            icon: const Icon(Icons.stop_circle_outlined),
                            label: const Text(StringsFa.singleProviderStop),
                          )
                        : FilledButton.icon(
                            onPressed: _run,
                            icon: const Icon(Icons.bolt),
                            label: const Text(StringsFa.singleProviderRetest),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _models.isEmpty
              ? Center(
                  child: Text(
                    _running
                        ? StringsFa.testingAllKeys
                        : StringsFa.providerTestEmpty,
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: _models.length,
                  itemBuilder: (context, index) =>
                      _ModelResultTile(model: _models[index]),
                ),
        ),
      ],
    );
  }
}

class _ModelResultTile extends StatelessWidget {
  const _ModelResultTile({required this.model});

  final LiveModelResult model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = model.result;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(
          result.ok ? Icons.check_circle : Icons.cancel,
          color: result.ok
              ? theme.colorScheme.primary
              : theme.colorScheme.error,
        ),
        title: Text(
          model.modelId,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          result.ok
              ? '${result.message} · ${formatLatency(result.latency)}'
              : '${result.message}'
                    '${result.httpStatus == null ? '' : ' (HTTP ${result.httpStatus})'}'
                    ' · ${formatLatency(result.latency)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
