import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// The capability matrix of one model.
///
/// The chips show what the model can really do, and the button runs the six
/// small requests that fill the matrix. The results are stored in the
/// database, so they survive a restart and stay readable offline.
class CapabilitySection extends ConsumerStatefulWidget {
  const CapabilitySection({
    super.key,
    required this.rowId,
    required this.model,
    required this.detail,
    required this.provider,
  });

  /// The catalog row the results are stored under.
  final String rowId;

  /// The model the matrix belongs to.
  final FreeModel model;

  /// The connection details of the model.
  final ModelDetail detail;

  /// The provider of the model, when the catalogue knows it.
  final ProviderInfo? provider;

  @override
  ConsumerState<CapabilitySection> createState() => _CapabilitySectionState();
}

class _CapabilitySectionState extends ConsumerState<CapabilitySection> {
  Map<Capability, CapabilityResult> _results =
      const <Capability, CapabilityResult>{};

  /// Whether a run happened. A stored result must not overwrite a fresh one.
  bool _ran = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStored();
  }

  Future<void> _loadStored() async {
    final stored =
        await ref.read(capabilityResultsProvider(widget.rowId).future);
    if (!mounted || _ran) return;
    setState(() => _results = stored);
  }

  Future<void> _run() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _ran = true;
      _error = null;
    });

    try {
      final results = await ref.read(capabilityServiceProvider).run(
            rowId: widget.rowId,
            provider: widget.provider,
            providerSlug: widget.model.providerSlug,
            baseUrl: widget.detail.baseUrl,
            modelId: widget.detail.modelId,
            apiFormat: widget.detail.apiFormat,
          );
      if (!mounted) return;
      setState(() {
        _results = {
          for (final result in results) result.capability: result,
        };
      });
    } catch (_) {
      if (mounted) setState(() => _error = StringsFa.probeUnknownError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = _results;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.grid_view,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  StringsFa.capabilityMatrix,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final capability in Capability.values)
                  _CapabilityChip(
                    capability: capability,
                    result: results[capability],
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                onPressed: _busy ? null : _run,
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
                          Text(StringsFa.capabilityTesting),
                        ],
                      )
                    : const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.science_outlined, size: 18),
                          SizedBox(width: 8),
                          Text(StringsFa.capabilityTest),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One capability of the matrix.
class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.capability, required this.result});

  final Capability capability;
  final CapabilityResult? result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ok = result?.ok;
    final color = ok == null
        ? theme.colorScheme.onSurfaceVariant
        : ok
            ? theme.colorScheme.primary
            : theme.colorScheme.error;
    final icon = ok == null
        ? Icons.help_outline
        : ok
            ? Icons.check_circle
            : Icons.cancel;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            StringsFa.capabilityLabel(capability),
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );

    final detail = result?.detail;
    if (detail == null || detail.isEmpty) return chip;
    return Tooltip(message: detail, child: chip);
  }
}
