import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/features/history/probe_history.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/utils/formatters.dart';

/// History of availability probes, newest first.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(probeHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.history)),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const _MessageState(
          icon: Icons.error_outline,
          title: StringsFa.loadError,
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return const _MessageState(
              icon: Icons.history_toggle_off,
              title: StringsFa.historyEmpty,
              subtitle: StringsFa.historyEmptyHint,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemCount: entries.length,
            itemBuilder: (context, index) =>
                _ProbeHistoryTile(entry: entries[index]),
          );
        },
      ),
    );
  }
}

class _ProbeHistoryTile extends StatelessWidget {
  const _ProbeHistoryTile({required this.entry});

  final ProbeHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final probe = entry.probe;
    final color =
        probe.ok ? theme.colorScheme.primary : theme.colorScheme.error;
    final latency = formatLatency(Duration(milliseconds: probe.latencyMs));

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              probe.ok ? Icons.check_circle : Icons.cancel,
              size: 22,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.modelName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (entry.providerName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.providerName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    probe.message,
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$latency • ${formatDateTime(probe.probedAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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
