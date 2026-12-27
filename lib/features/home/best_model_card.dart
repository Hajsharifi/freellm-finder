import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/model_stability.dart';
import 'package:freellm_finder/eval/fa_quality_eval.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/config_export.dart';
import 'package:freellm_finder/utils/fa_digits.dart';

/// «بهترین مدل الان»: the one model to use right now, ranked by Persian
/// quality (when evaluated), recent stability and latency, with a
/// copy-config button and a quality-eval button.
///
/// Hidden until a live test has found an answering model: recommending
/// from the catalogue alone would be a guess dressed as a measurement.
class BestModelCard extends ConsumerStatefulWidget {
  const BestModelCard({super.key});

  @override
  ConsumerState<BestModelCard> createState() => _BestModelCardState();
}

class _BestModelCardState extends ConsumerState<BestModelCard> {
  bool _evaluating = false;
  int _evalDone = 0;

  Future<void> _copyConfig(BestModelCandidate best) async {
    final provider = _providerOf(best.providerSlug);
    if (provider == null) return;
    final config = toolConfigForLiveModel(
      providerName: best.providerName,
      providerSlug: provider.slug,
      modelId: best.modelId,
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

  /// Runs the twelve Persian tests on [best], judged by a live model of a
  /// different provider when one is available.
  Future<void> _runQualityEval(BestModelCandidate best) async {
    if (_evaluating) return;
    final provider = _providerOf(best.providerSlug);
    if (provider == null) return;
    final keys = ref.read(keyStoreProvider);
    final apiKey = await keys.read(best.providerSlug) ?? '';
    if (provider.requiresKey && apiKey.trim().isEmpty) return;

    // Judge: first answering model of another provider that has a key.
    // Same-provider judging is refused on purpose (self-judge bias).
    ({ProviderInfo provider, String modelId, String apiKey})? judge;
    final live = ref.read(liveModelsProvider).valueOrNull ?? const [];
    for (final row in live) {
      if (!row.ok || row.providerSlug == best.providerSlug) continue;
      final judgeProvider = _providerOf(row.providerSlug);
      if (judgeProvider == null) continue;
      final judgeKey = await keys.read(row.providerSlug) ?? '';
      if (judgeProvider.requiresKey && judgeKey.trim().isEmpty) continue;
      judge = (provider: judgeProvider, modelId: row.modelId, apiKey: judgeKey);
      break;
    }

    setState(() {
      _evaluating = true;
      _evalDone = 0;
    });
    try {
      final result =
          await QualityEvalService(
            chat: dioEvalChat(ref.read(dioProvider)),
          ).evaluate(
            provider: provider,
            modelId: best.modelId,
            apiKey: apiKey,
            judge: judge,
            onProgress: (done, total) {
              if (mounted) setState(() => _evalDone = done);
            },
          );
      await ref
          .read(databaseProvider)
          .putQualityScore(
            QualityScoresCompanion.insert(
              providerSlug: best.providerSlug,
              modelId: best.modelId,
              score: result.score,
              testsPassed: result.testsPassed,
              testsTotal: result.testsTotal,
              judgeProviderSlug: Value(result.judgeProviderSlug),
              evaluatedAt: DateTime.now(),
            ),
          );
      ref.invalidate(qualityScoresProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            StringsFa.qualityEvalDone(
              result.testsPassed,
              result.testsTotal,
              result.judgeProviderSlug != null,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _evaluating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = ref.watch(bestModelNowProvider);
    if (best == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final stability = best.stability;
    final quality = best.qualityScore;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  StringsFa.bestModelNow,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${best.providerName} / ${best.modelId}',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _Fact(
                  label: StringsFa.bestModelLatency,
                  value: faDigits('${best.avgLatencyMs ?? best.latencyMs} ms'),
                ),
                _Fact(
                  label: StringsFa.stability7Days,
                  value: stability == null
                      ? StringsFa.notMeasuredYet
                      : faDigits('${(stability * 100).round()}٪'),
                ),
                _Fact(
                  label: StringsFa.persianQuality,
                  value: quality == null
                      ? StringsFa.notMeasuredYet
                      : faDigits('${(quality * 100).round()}٪'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _copyConfig(best),
                    icon: const Icon(Icons.content_copy_outlined, size: 18),
                    label: const Text(StringsFa.copyConfig),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _evaluating ? null : () => _runQualityEval(best),
                    icon: _evaluating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(
                      _evaluating
                          ? StringsFa.qualityEvalRunning(_evalDone)
                          : StringsFa.runQualityEval,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextSpan(
            text: value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// In-app notice for models that used to answer and now fail.
///
/// Based on the stored live-test history; hidden when nothing died.
class ModelDeathNotices extends ConsumerWidget {
  const ModelDeathNotices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(modelDeathNoticesProvider);
    if (notices.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final catalog = ref.watch(catalogProvider).valueOrNull;
    final providers = {
      for (final p in catalog?.providers ?? const <ProviderInfo>[])
        p.slug: p.name,
    };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.heart_broken_outlined,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  StringsFa.modelDeathTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final notice in notices.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  StringsFa.modelDeathLine(
                    providers[notice.providerSlug] ?? notice.providerSlug,
                    notice.modelId,
                    notice.errorKind,
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
