import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

const String _repoUrl = 'https://github.com/Hajsharifi/freellm-finder';

/// App settings: currently the light/dark/system appearance choice.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final packageInfo = ref.watch(packageInfoProvider).valueOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            StringsFa.appearance,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: const Text(StringsFa.themeSystem),
                  value: ThemeMode.system,
                  groupValue: themeMode,
                  onChanged: (value) => _set(ref, value),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text(StringsFa.themeLight),
                  value: ThemeMode.light,
                  groupValue: themeMode,
                  onChanged: (value) => _set(ref, value),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text(StringsFa.themeDark),
                  value: ThemeMode.dark,
                  groupValue: themeMode,
                  onChanged: (value) => _set(ref, value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            StringsFa.about,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text(StringsFa.version),
                  subtitle: Text(packageInfo?.version ?? '—'),
                ),
                ListTile(
                  leading: const Icon(Icons.code),
                  title: const Text(StringsFa.githubRepo),
                  subtitle: const Text(_repoUrl),
                  onTap: () => _openRepo(ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _openRepo(WidgetRef ref) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    await launcher(Uri.parse(_repoUrl));
  }

  static void _set(WidgetRef ref, ThemeMode? mode) {
    if (mode == null) return;
    ref.read(themeModeProvider.notifier).setMode(mode);
  }
}
