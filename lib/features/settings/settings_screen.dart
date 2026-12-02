import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
            StringsFa.backup,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file),
                  title: const Text(StringsFa.exportHistory),
                  onTap: () => _export(context, ref, includeKeys: false),
                ),
                ListTile(
                  leading: const Icon(Icons.key),
                  title: const Text(StringsFa.exportKeys),
                  subtitle: const Text(StringsFa.exportKeysWarning),
                  onTap: () => _confirmExportKeys(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.download),
                  title: const Text(StringsFa.importBackup),
                  onTap: () => _import(context, ref),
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

  static Future<void> _export(
    BuildContext context,
    WidgetRef ref, {
    required bool includeKeys,
  }) async {
    try {
      final json = await ref
          .read(backupServiceProvider)
          .export(includeKeys: includeKeys);
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/freellm-backup.json');
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'FreeLLM Finder backup',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsFa.backupError)),
        );
      }
    }
  }

  static Future<void> _confirmExportKeys(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.exportKeys),
        content: const Text(StringsFa.exportKeysWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(StringsFa.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(StringsFa.continueLabel),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _export(context, ref, includeKeys: true);
    }
  }

  static Future<void> _import(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      final bytes = result?.files.single.bytes;
      if (bytes == null) return;
      final count = await ref
          .read(backupServiceProvider)
          .import(utf8.decode(bytes));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(StringsFa.backupImported(count))),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsFa.backupError)),
        );
      }
    }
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
