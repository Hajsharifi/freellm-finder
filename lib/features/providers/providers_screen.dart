import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/provider_health.dart';
import 'package:freellm_finder/features/common/custom_provider_badge.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// Lists every provider and lets the user test a sample of its models with the
/// stored API key.
class ProvidersScreen extends ConsumerWidget {
  const ProvidersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(catalogProvider);
    final savedAsync = ref.watch(savedKeysProvider);
    final providers = ref.watch(effectiveProvidersProvider);
    final health = ref.watch(providerHealthProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFa.providers),
        actions: [
          IconButton(
            tooltip: StringsFa.addCustomProvider,
            onPressed: () => context.push('/providers/custom'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: _buildBody(
        context,
        ref,
        snapshotAsync: snapshotAsync,
        providers: providers,
        health: health,
        savedKeys: savedAsync.valueOrNull ?? const <String>{},
      ),
    );
  }

  /// Builds the provider list.
  ///
  /// The list comes from [effectiveProvidersProvider], so a user-defined
  /// provider stays visible even when the bundled catalog fails to load, and
  /// the base-URL overrides are already applied there.
  Widget _buildBody(
    BuildContext context,
    WidgetRef ref, {
    required AsyncValue<CatalogSnapshot> snapshotAsync,
    required List<ProviderInfo> providers,
    required ProviderHealthSnapshot? health,
    required Set<String> savedKeys,
  }) {
    if (providers.isEmpty) {
      return snapshotAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorState(
          onRetry: () => ref.read(catalogRepositoryProvider).refresh(),
        ),
        data: (snapshot) => const _EmptyState(),
      );
    }

    final models = snapshotAsync.valueOrNull?.models ?? const <FreeModel>[];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: providers.length,
      itemBuilder: (context, index) {
        final provider = providers[index];
        return _ProviderCard(
          key: ValueKey(provider.slug),
          provider: provider,
          models: models,
          hasSavedKey: savedKeys.contains(provider.slug),
          health: health?.forProvider(provider.slug),
        );
      },
    );
  }
}

class _ProviderCard extends ConsumerStatefulWidget {
  const _ProviderCard({
    super.key,
    required this.provider,
    required this.models,
    required this.hasSavedKey,
    this.health,
  });

  final ProviderInfo provider;
  final List<FreeModel> models;
  final bool hasSavedKey;
  final ProviderHealth? health;

  @override
  ConsumerState<_ProviderCard> createState() => _ProviderCardState();
}

class _ProviderCardState extends ConsumerState<_ProviderCard> {
  bool _running = false;
  int _done = 0;
  int _total = 0;
  ProviderProbeSummary? _summary;

  Future<void> _run() async {
    if (_running) return;

    setState(() {
      _running = true;
      _summary = null;
      _done = 0;
      _total = 0;
    });

    void onProgress(int done, int total) {
      if (!mounted) return;
      setState(() {
        _done = done;
        _total = total;
      });
    }

    try {
      final ProviderProbeSummary summary;
      if (widget.provider.isCustom) {
        summary = await ref.read(customProviderProbeServiceProvider).run(
              provider: widget.provider,
              onProgress: onProgress,
            );
      } else {
        summary = await ref.read(providerProbeServiceProvider).runProviderProbe(
              provider: widget.provider,
              models: widget.models,
              onProgress: onProgress,
            );
      }
      if (!mounted) return;
      setState(() {
        _running = false;
        _summary = summary;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _running = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(StringsFa.probeUnknownError)),
        );
    }
  }

  /// Asks for confirmation and then deletes the custom provider.
  Future<void> _delete() async {
    // The messenger is taken before any await: it lives in the app, so the
    // message still reaches the user when this card is gone by then.
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.deleteCustomProvider),
        content: const Text(StringsFa.deleteCustomProviderConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(StringsFa.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(StringsFa.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(customProviderRepositoryProvider)
          .delete(widget.provider.slug);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text(StringsFa.customProviderDeleted)));
    } on CustomProviderKeyLostException {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
              content: Text(StringsFa.customProviderDeleteKeyLostError)),
        );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(StringsFa.customProviderDeleteError)),
        );
    }
  }

  Future<void> _openKeyPage(String url) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    var opened = false;
    try {
      opened = await launcher(Uri.parse(url));
    } catch (_) {
      opened = false;
    }
    if (opened) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(StringsFa.openLinkError)));
  }

  String get _progressLabel {
    if (_total == 0) return StringsFa.testingProvider;
    return StringsFa.providerTestProgress(_done, _total);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = widget.provider;
    final blockedReason = _blockedReason(provider.slug);
    final canTest = blockedReason == null &&
        (widget.hasSavedKey || !provider.requiresKey) &&
        !_running;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    provider.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (provider.isCustom) const CustomProviderBadge(),
                if (widget.hasSavedKey) const _SavedBadge(),
                if (provider.isCustom)
                  IconButton(
                    tooltip: StringsFa.editCustomProvider,
                    onPressed: () =>
                        context.push('/providers/custom/${provider.slug}'),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                if (provider.isCustom)
                  IconButton(
                    tooltip: StringsFa.deleteCustomProvider,
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                if (!provider.isCustom)
                  IconButton(
                    tooltip: StringsFa.editBaseUrl,
                    onPressed: () => _editBaseUrl(context),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!provider.isCustom) _StatusChip(status: provider.status),
                if (widget.health?.preferred != null)
                  _HealthChip(region: widget.health!.preferred!),
                if (widget.health?.hasOutage ?? false) const _OutageChip(),
                Text(
                  provider.isCustom
                      ? _customModelCount(provider)
                      : StringsFa.freeModelsCount(provider.freeModelsCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (provider.baseUrl != null) ...[
              const SizedBox(height: 8),
              Text(
                provider.baseUrl!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: canTest ? _run : null,
                  child: _running
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text(_progressLabel),
                          ],
                        )
                      : const Text(StringsFa.testProvider),
                ),
                if (!provider.isCustom && provider.apiKeyUrl != null)
                  TextButton.icon(
                    onPressed: () => _openKeyPage(provider.apiKeyUrl!),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text(StringsFa.getApiKey),
                  ),
              ],
            ),
            if (blockedReason != null) ...[
              const SizedBox(height: 6),
              Text(
                blockedReason,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else if (!widget.hasSavedKey && provider.requiresKey) ...[
              const SizedBox(height: 6),
              Text(
                StringsFa.providerTestNeedsKey,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => context.push('/keys'),
                  icon: const Icon(Icons.vpn_key_outlined, size: 18),
                  label: const Text(StringsFa.manageKeys),
                ),
              ),
            ],
            if (_summary != null) ...[
              const SizedBox(height: 10),
              _SummaryView(summary: _summary!),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editBaseUrl(BuildContext context) async {
    final controller =
        TextEditingController(text: widget.provider.baseUrl ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.editBaseUrl),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://api.example.com/v1',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(StringsFa.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text(StringsFa.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    await ref
        .read(databaseProvider)
        .setProviderBaseUrl(widget.provider.slug, value);
  }

  static String? _blockedReason(String slug) {
    switch (slug) {
      case 'cloudflare-workers-ai':
        return StringsFa.testUnavailableCloudflare;
      case 'aion-labs':
        return StringsFa.testUnavailableAion;
      default:
        return null;
    }
  }

  /// The model count of a custom provider, or the auto-discovery hint.
  static String _customModelCount(ProviderInfo provider) {
    if (provider.modelIds.isEmpty) return StringsFa.customProviderAutoModels;
    return StringsFa.freeModelsCount(provider.modelIds.length);
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary});

  final ProviderProbeSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (summary.error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                size: 18,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  summary.error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (summary.technicalDetail != null &&
              summary.technicalDetail!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              summary.technicalDetail!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      );
    }

    if (summary.total == 0) {
      return Text(
        StringsFa.providerTestEmpty,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    final allFailed = summary.succeeded == 0;
    final headline = allFailed
        ? StringsFa.providerTestNone
        : StringsFa.providerTestSummary(summary.succeeded, summary.total);
    final color =
        allFailed ? theme.colorScheme.error : theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              allFailed ? Icons.error_outline : Icons.check_circle,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                headline,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (summary.stoppedEarly) ...[
          const SizedBox(height: 4),
          Text(
            StringsFa.providerTestRateLimited,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final outcome in summary.outcomes) _OutcomeRow(outcome: outcome),
      ],
    );
  }
}

class _OutcomeRow extends StatelessWidget {
  const _OutcomeRow({required this.outcome});

  final ProviderProbeOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = outcome.result;
    final color =
        result.ok ? theme.colorScheme.primary : theme.colorScheme.error;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            result.ok ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  outcome.model.displayName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${result.message} — ${formatLatency(result.latency)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
                if (!result.ok &&
                    result.technicalDetail != null &&
                    result.technicalDetail!.isNotEmpty)
                  Text(
                    result.technicalDetail!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (!result.ok && _isDnsError(result.technicalDetail))
                  Text(
                    StringsFa.dnsHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _HealthChip extends StatelessWidget {
  const _HealthChip({required this.region});

  final RegionHealth region;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final healthy = region.uptimePct >= 99;
    final color = healthy ? theme.colorScheme.primary : theme.colorScheme.error;
    return Tooltip(
      message: StringsFa.healthTooltip(
        region.p50Ms,
        region.p95Ms,
        region.uptimePct,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.speed, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              StringsFa.healthLatency(region.p50Ms),
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutageChip extends StatelessWidget {
  const _OutageChip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;
    return Tooltip(
      message: StringsFa.healthOutageTooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              StringsFa.healthOutage,
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedBadge extends StatelessWidget {
  const _SavedBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle,
            size: 16,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            StringsFa.saved,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.dns_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.noModels,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              StringsFa.noModelsHint,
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.loadError,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(StringsFa.retry),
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
