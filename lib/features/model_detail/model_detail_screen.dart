import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/features/capability/capability_section.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/config_export.dart';
import 'package:freellm_finder/utils/curl_command.dart';
import 'package:freellm_finder/utils/formatters.dart';

const String _freellmBaseUrl = 'https://freellm.net';

/// Full detail view for a single catalog model.
///
/// Catalog data comes from the cached snapshot; the copy-ready connection
/// details are fetched from the model's freellm.net page. When that fetch
/// fails the screen keeps showing the catalog data and notes that the API
/// details are unavailable.
class ModelDetailScreen extends ConsumerWidget {
  const ModelDetailScreen({super.key, required this.rowId});

  final String rowId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(catalogProvider);
    final isFavorite =
        ref.watch(favoritesProvider).valueOrNull?.contains(rowId) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFa.modelDetail),
        actions: [
          IconButton(
            tooltip:
                isFavorite ? StringsFa.removeFavorite : StringsFa.addFavorite,
            onPressed: () => ref.read(databaseProvider).toggleFavorite(rowId),
            icon: Icon(isFavorite ? Icons.star : Icons.star_border),
          ),
        ],
      ),
      body: snapshotAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const _MessageState(
          icon: Icons.error_outline,
          title: StringsFa.loadError,
        ),
        data: (snapshot) {
          final model = _findModel(snapshot.models);
          if (model == null) {
            return const _MessageState(
              icon: Icons.search_off,
              title: StringsFa.modelNotFound,
              subtitle: StringsFa.modelNotFoundHint,
            );
          }
          final detailUrl = model.detailPath.isEmpty
              ? null
              : '$_freellmBaseUrl${model.detailPath}';
          final detailAsync = detailUrl == null
              ? null
              : ref.watch(modelDetailProvider(detailUrl));
          return _DetailBody(
            model: model,
            provider: _findProvider(snapshot.providers, model.providerSlug),
            detailAsync: detailAsync,
            detailUrl: detailUrl,
          );
        },
      ),
    );
  }

  FreeModel? _findModel(List<FreeModel> models) {
    for (final model in models) {
      if (model.rowId == rowId) return model;
    }
    return null;
  }

  static ProviderInfo? _findProvider(
    List<ProviderInfo> providers,
    String slug,
  ) {
    for (final provider in providers) {
      if (provider.slug == slug) return provider;
    }
    return null;
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({
    required this.model,
    required this.provider,
    required this.detailAsync,
    required this.detailUrl,
  });

  final FreeModel model;
  final ProviderInfo? provider;
  final AsyncValue<ModelDetail>? detailAsync;
  final String? detailUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeaderCard(model: model),
          const SizedBox(height: 12),
          _InfoCard(model: model),
          const SizedBox(height: 12),
          _ApiDetailsCard(detailAsync: detailAsync),
          if (detailAsync?.valueOrNull != null) ...[
            const SizedBox(height: 12),
            CapabilitySection(
              rowId: model.rowId,
              model: model,
              detail: detailAsync!.valueOrNull!,
              provider: provider,
            ),
          ],
          const SizedBox(height: 16),
          _Actions(
            model: model,
            provider: provider,
            detailAsync: detailAsync,
            detailUrl: detailUrl,
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.model});

  final FreeModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = model.score;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    model.displayName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (score != null) ...[
                  const SizedBox(width: 8),
                  _ScoreBadge(score: score),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              model.providerName,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (model.verified)
                  const _MetaChip(
                    icon: Icons.verified,
                    label: StringsFa.verified,
                    highlighted: true,
                  ),
                if (model.noCreditCard)
                  const _MetaChip(
                    icon: Icons.credit_card_off,
                    label: StringsFa.noCreditCardShort,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.model});

  final FreeModel model;

  @override
  Widget build(BuildContext context) {
    final modalities = _orderedModalities();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoRow(
              label: StringsFa.contextWindow,
              value: formatContextTokens(model.contextTokens),
            ),
            const Divider(height: 20),
            _InfoRow(
              label: StringsFa.rateLimit,
              value: model.rateLimitText ?? '—',
            ),
            const Divider(height: 20),
            _InfoRow(
              label: StringsFa.releasedAt,
              value: formatDate(model.releasedAt),
            ),
            const Divider(height: 20),
            _InfoRow(label: StringsFa.status, value: model.statusText),
            const Divider(height: 20),
            _InfoRow(
              label: StringsFa.modalities,
              value: modalities.isEmpty ? '—' : modalities.join('، '),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _orderedModalities() {
    final ordered = <String>[];
    for (final modality in StringsFa.modalityOrder) {
      if (model.modalities.contains(modality)) {
        ordered.add(StringsFa.modalityLabel(modality));
      }
    }
    final extras = model.modalities
        .where((modality) => !StringsFa.modalityOrder.contains(modality))
        .toList()
      ..sort();
    return [...ordered, ...extras];
  }
}

class _ApiDetailsCard extends StatelessWidget {
  const _ApiDetailsCard({required this.detailAsync});

  final AsyncValue<ModelDetail>? detailAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = detailAsync;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.api,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  StringsFa.apiDetails,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (detail == null)
              const _ApiDetailsUnavailable()
            else
              detail.when(
                loading: () => Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      StringsFa.loading,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                error: (error, stackTrace) => const _ApiDetailsUnavailable(),
                data: (value) => Column(
                  children: [
                    _ApiValueRow(
                      label: StringsFa.baseUrl,
                      value: value.baseUrl,
                    ),
                    const Divider(height: 20),
                    _ApiValueRow(
                      label: StringsFa.modelId,
                      value: value.modelId,
                    ),
                    if (value.apiFormat.isNotEmpty) ...[
                      const Divider(height: 20),
                      _ApiValueRow(
                        label: StringsFa.apiFormat,
                        value: value.apiFormat,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () => _copyCurl(context, value),
                        icon: const Icon(Icons.terminal, size: 18),
                        label: const Text(StringsFa.copyCurl),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyCurl(BuildContext context, ModelDetail detail) async {
    final command = buildCurlCommand(
      baseUrl: detail.baseUrl,
      modelId: detail.modelId,
      apiFormat: detail.apiFormat,
    );
    await Clipboard.setData(ClipboardData(text: command));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsFa.copied)),
    );
  }
}

class _ApiDetailsUnavailable extends StatelessWidget {
  const _ApiDetailsUnavailable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.info_outline,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            StringsFa.apiDetailsUnavailable,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends ConsumerStatefulWidget {
  const _Actions({
    required this.model,
    required this.provider,
    required this.detailAsync,
    required this.detailUrl,
  });

  final FreeModel model;
  final ProviderInfo? provider;
  final AsyncValue<ModelDetail>? detailAsync;
  final String? detailUrl;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _busy = false;
  ProbeResult? _result;
  bool _configCopied = false;

  /// Copies the model's tool configuration to the clipboard.
  ///
  /// The copied text carries the key placeholder only, so the clipboard never
  /// holds the real key and the configuration stays safe to paste into a tool.
  Future<void> _copyConfig() async {
    final detail = widget.detailAsync?.valueOrNull;
    if (detail == null) return;
    final config = toolConfigForModel(widget.model, detail: detail);
    if (config == null) return;

    await Clipboard.setData(ClipboardData(text: config.toJson()));
    if (!mounted) return;
    setState(() => _configCopied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsFa.configCopied)),
    );
  }

  Future<void> _runProbe() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _result = null;
    });

    ProbeResult result;
    try {
      var detail = widget.detailAsync?.valueOrNull;
      if (detail == null) {
        final detailUrl = widget.detailUrl;
        if (detailUrl != null) {
          ref.invalidate(modelDetailProvider(detailUrl));
          try {
            detail = await ref.read(modelDetailProvider(detailUrl).future);
          } catch (error) {
            _finish(
              ProbeResult(
                ok: false,
                message: StringsFa.detailFetchFailed,
                latency: Duration.zero,
                stage: ProbeStage.detail,
                technicalDetail: error.toString(),
              ),
            );
            return;
          }
        } else {
          final baseUrl = widget.provider?.baseUrl;
          if (baseUrl == null || baseUrl.trim().isEmpty) {
            _finish(
              const ProbeResult(
                ok: false,
                message: StringsFa.baseUrlMissing,
                latency: Duration.zero,
                stage: ProbeStage.detail,
              ),
            );
            return;
          }
          detail = ModelDetail(
            modelId: widget.model.rowId,
            baseUrl: baseUrl,
            apiFormat: _inferredApiFormat(),
          );
        }
      }

      final resolvedDetail = detail;
      if (resolvedDetail == null) {
        _finish(
          const ProbeResult(
            ok: false,
            message: StringsFa.detailFetchFailed,
            latency: Duration.zero,
            stage: ProbeStage.detail,
          ),
        );
        return;
      }

      result = await ref
          .read(probeServiceProvider)
          .runProbe(widget.model, resolvedDetail);
    } catch (error) {
      result = ProbeResult(
        ok: false,
        message: StringsFa.probeUnknownError,
        latency: Duration.zero,
        technicalDetail: error.runtimeType.toString(),
      );
    }

    _finish(result);
  }

  void _finish(ProbeResult result) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  /// Best-effort API format when the freellm detail page is unavailable.
  String _inferredApiFormat() {
    switch (widget.model.providerSlug) {
      case 'google-gemini':
        return 'Gemini generateContent';
      case 'cohere':
        return 'Cohere v2';
      default:
        return 'OpenAI Chat Completions';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apiKeyUrl = widget.provider?.apiKeyUrl;
    final testBlockedReason = _testBlockedReason(widget.provider?.slug);
    final savedAsync = ref.watch(savedKeysProvider);
    final hasKey =
        savedAsync.valueOrNull?.contains(widget.model.providerSlug) ?? false;
    final freellmUrl = widget.model.detailPath.isEmpty
        ? null
        : '$_freellmBaseUrl${widget.model.detailPath}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed:
              apiKeyUrl == null ? null : () => _open(context, ref, apiKeyUrl),
          child: const Text(StringsFa.getApiKey),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: widget.detailAsync?.valueOrNull == null
              ? null
              : _configCopied
                  ? null
                  : _copyConfig,
          icon: Icon(_configCopied ? Icons.check : Icons.copy, size: 18),
          label: Text(
              _configCopied ? StringsFa.configCopied : StringsFa.copyConfig),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed:
              testBlockedReason == null && !_busy && hasKey ? _runProbe : null,
          child: _busy
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text(StringsFa.test),
                  ],
                )
              : const Text(StringsFa.test),
        ),
        if (testBlockedReason != null) ...[
          const SizedBox(height: 6),
          Text(
            testBlockedReason,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ] else if (!hasKey) ...[
          const SizedBox(height: 6),
          Text(
            StringsFa.testNeedsKey,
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
        if (_result != null) ...[
          const SizedBox(height: 10),
          _ProbeResultView(result: _result!),
        ],
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed:
              freellmUrl == null ? null : () => _open(context, ref, freellmUrl),
          child: const Text(StringsFa.freellmPage),
        ),
      ],
    );
  }

  static String? _testBlockedReason(String? slug) {
    switch (slug) {
      case 'cloudflare-workers-ai':
        return StringsFa.testUnavailableCloudflare;
      case 'aion-labs':
        return StringsFa.testUnavailableAion;
      default:
        return null;
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, String url) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    var launched = false;
    try {
      launched = await launcher(Uri.parse(url));
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsFa.openLinkError)),
      );
    }
  }
}

class _ProbeResultView extends StatelessWidget {
  const _ProbeResultView({required this.result});

  final ProbeResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        result.ok ? theme.colorScheme.primary : theme.colorScheme.error;
    final latency = formatLatency(result.latency);
    final text = result.ok
        ? '${result.message} — $latency'
        : '${StringsFa.probeErrorPrefix}: ${result.message} — $latency';
    final hasDetails = result.technicalDetail != null ||
        result.httpStatus != null ||
        result.endpoint != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              result.ok ? Icons.check_circle : Icons.error_outline,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
        if (!result.ok && result.message == StringsFa.probeMissingKey) ...[
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => context.push('/keys'),
              icon: const Icon(Icons.vpn_key_outlined, size: 18),
              label: const Text(StringsFa.manageKeys),
            ),
          ),
        ],
        // A network failure is the one a user cannot fix by reading a message:
        // the diagnostics screen is what separates DNS, TCP and HTTPS, so the
        // path from the failure to that screen is one tap.
        if (!result.ok &&
            (result.message == StringsFa.probeNetworkError ||
                result.stage == ProbeStage.request)) ...[
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => context.push('/diagnostics'),
              icon: const Icon(Icons.network_check, size: 18),
              label: const Text(StringsFa.diagnoseNetwork),
            ),
          ),
        ],
        if (hasDetails) ...[
          const SizedBox(height: 4),
          _TechnicalDetails(result: result),
        ],
      ],
    );
  }
}

/// Collapsible diagnostics for a probe result.
///
/// Every value shown here has already been redacted by [ProbeService], so the
/// API key can never appear in the expanded section.
class _TechnicalDetails extends StatefulWidget {
  const _TechnicalDetails({required this.result});

  final ProbeResult result;

  @override
  State<_TechnicalDetails> createState() => _TechnicalDetailsState();
}

class _TechnicalDetailsState extends State<_TechnicalDetails> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = widget.result;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
              size: 18,
            ),
            label: const Text(StringsFa.technicalDetails),
          ),
        ),
        if (_expanded)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TechnicalRow(
                  label: StringsFa.probeStage,
                  value: _stageLabel(result.stage),
                ),
                if (result.httpStatus != null)
                  _TechnicalRow(
                    label: StringsFa.probeHttpStatus,
                    value: '${result.httpStatus}',
                  ),
                if (result.endpoint != null)
                  _TechnicalRow(
                    label: StringsFa.probeEndpoint,
                    value: result.endpoint!,
                  ),
                if (result.technicalDetail != null)
                  _TechnicalRow(
                    label: StringsFa.probeTechnicalDetail,
                    value: result.technicalDetail!,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static String _stageLabel(ProbeStage stage) {
    switch (stage) {
      case ProbeStage.detail:
        return StringsFa.probeStageDetail;
      case ProbeStage.key:
        return StringsFa.probeStageKey;
      case ProbeStage.adapter:
        return StringsFa.probeStageAdapter;
      case ProbeStage.request:
        return StringsFa.probeStageRequest;
      case ProbeStage.response:
        return StringsFa.probeStageResponse;
    }
  }
}

class _TechnicalRow extends StatelessWidget {
  const _TechnicalRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(value, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _ApiValueRow extends StatelessWidget {
  const _ApiValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: StringsFa.copy,
          visualDensity: VisualDensity.compact,
          onPressed: () => _copy(context),
          icon: const Icon(Icons.copy, size: 18),
        ),
      ],
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsFa.copied)),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: '${StringsFa.score}: $score',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '$score',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    this.icon,
    this.highlighted = false,
  });

  final String label;
  final IconData? icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = highlighted
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurfaceVariant;
    final background = highlighted
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.surfaceContainerHighest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
