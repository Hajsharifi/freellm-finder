import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

/// App settings: currently the light/dark/system appearance choice.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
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
        ],
      ),
    );
  }

  static void _set(WidgetRef ref, ThemeMode? mode) {
    if (mode == null) return;
    ref.read(themeModeProvider.notifier).setMode(mode);
  }
}
