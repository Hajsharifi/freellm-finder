import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';

/// The secondary screens of the app.
///
/// The bottom navigation holds the four destinations the user moves between
/// all day. Everything else — the providers, the history, the settings — lives
/// here, so the bar stays short enough to be read at a glance.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.more)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          _MoreTile(
            icon: Icons.dns_outlined,
            title: StringsFa.providers,
            subtitle: StringsFa.providersSubtitle,
            onTap: () => context.push('/providers'),
          ),
          _MoreTile(
            icon: Icons.history,
            title: StringsFa.history,
            subtitle: StringsFa.historySubtitle,
            onTap: () => context.push('/history'),
          ),
          _MoreTile(
            icon: Icons.settings_outlined,
            title: StringsFa.settings,
            subtitle: StringsFa.settingsSubtitle,
            onTap: () => context.push('/settings'),
          ),
          _MoreTile(
            icon: Icons.query_stats_outlined,
            title: StringsFa.usageStats,
            subtitle: StringsFa.usageSubtitle,
            onTap: () => context.push('/usage'),
          ),
          _MoreTile(
            icon: Icons.network_check,
            title: StringsFa.networkDiagnostics,
            subtitle: StringsFa.diagnosticsSubtitle,
            onTap: () => context.push('/diagnostics'),
          ),
        ],
      ),
    );
  }
}

/// A row of the "more" screen: an icon, a title and a short explanation.
class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}
