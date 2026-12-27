import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/app_version.dart';
import 'package:freellm_finder/backup/backup_file.dart';
import 'package:freellm_finder/backup/backup_preview.dart';
import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/backup/encrypted_backup.dart';
import 'package:freellm_finder/data/data_wipe.dart';
import 'package:freellm_finder/data/key_audit_repository.dart';
import 'package:freellm_finder/utils/fa_digits.dart';
import 'package:freellm_finder/utils/formatters.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/network/doh_settings.dart';
import 'package:freellm_finder/network/proxy_settings.dart';
import 'package:freellm_finder/probe/redaction_settings.dart';
import 'package:freellm_finder/features/settings/sync_card.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/opencode_config_export.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

const String _repoUrl = 'https://github.com/Hajsharifi/freellm-finder';

/// App settings: appearance, backup, and about.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final proxy = ref.watch(proxyProvider);
    final audit = ref.watch(keyAuditEntriesProvider);
    final dohEnabled = ref.watch(dohProvider);
    final customDoh = ref.watch(customDohProvider);
    final maskingLength = ref.watch(redactionSettingsProvider);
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
            child: RadioGroup<ThemeMode>(
              groupValue: themeMode,
              onChanged: (value) => _set(ref, value),
              child: const Column(
                children: [
                  RadioListTile<ThemeMode>(
                    title: Text(StringsFa.themeSystem),
                    value: ThemeMode.system,
                  ),
                  RadioListTile<ThemeMode>(
                    title: Text(StringsFa.themeLight),
                    value: ThemeMode.light,
                  ),
                  RadioListTile<ThemeMode>(
                    title: Text(StringsFa.themeDark),
                    value: ThemeMode.dark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            StringsFa.network,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lan),
                  title: const Text(StringsFa.httpProxy),
                  subtitle: Text(proxy ?? StringsFa.proxyNone),
                  onTap: () => _editProxy(context, ref),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.dns_outlined),
                  title: const Text(StringsFa.dohTitle),
                  subtitle: const Text(StringsFa.dohSubtitle),
                  value: dohEnabled,
                  onChanged: (value) =>
                      ref.read(dohProvider.notifier).setEnabled(value),
                ),
                ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text(StringsFa.customDoh),
                  subtitle: Text(customDoh ?? StringsFa.customDohNone),
                  onTap: () => _editCustomDoh(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.network_check),
                  title: const Text(StringsFa.networkDiagnostics),
                  onTap: () => context.push('/diagnostics'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SyncCard(),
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
                  leading: const Icon(Icons.copy),
                  title: const Text(StringsFa.exportHistory),
                  onTap: () => _exportBackup(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.key),
                  title: const Text(StringsFa.exportKeys),
                  subtitle: const Text(StringsFa.exportKeysWarning),
                  onTap: () => _confirmExportKeys(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text(StringsFa.exportEncryptedBackup),
                  subtitle: const Text(StringsFa.exportEncryptedBackupSubtitle),
                  onTap: () => _exportEncrypted(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: const Text(StringsFa.importFromFile),
                  onTap: () => _importFromFile(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.paste),
                  title: const Text(StringsFa.importBackup),
                  onTap: () => _import(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.terminal_outlined),
                  title: const Text(StringsFa.exportOpenCode),
                  subtitle: const Text(StringsFa.exportOpenCodeSubtitle),
                  onTap: () => _exportOpenCode(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            StringsFa.privacy,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.blur_on),
                  title: const Text(StringsFa.maskingThreshold),
                  subtitle: Text(
                    '${StringsFa.maskingThresholdSubtitle}\n'
                    '${StringsFa.maskingThresholdValue(maskingLength)}',
                  ),
                  onTap: () => _editMaskingThreshold(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: const Text(StringsFa.deleteAllData),
                  subtitle: const Text(StringsFa.deleteAllDataSubtitle),
                  onTap: () => _confirmDeleteAll(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            StringsFa.keyAudit,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(child: _KeyAuditCard(entries: audit.valueOrNull)),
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
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text(StringsFa.version),
                  subtitle: Text(appVersion),
                ),
                ListTile(
                  leading: const Icon(Icons.code),
                  title: const Text(StringsFa.githubRepo),
                  subtitle: const Text(_repoUrl),
                  onTap: () => _openRepo(ref),
                ),
                ListTile(
                  leading: const Icon(Icons.speed),
                  title: const Text(StringsFa.healthSource),
                  subtitle: const Text(StringsFa.healthSourceSubtitle),
                  onTap: () => _openHealthSource(ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a ready `opencode.json` from the providers whose key is saved
  /// and saves it through the document picker (clipboard as fallback).
  ///
  /// Real keys are embedded only after the user picks that option in the
  /// dialog; the default reads them from environment variables.
  static Future<void> _exportOpenCode(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final snapshot = ref.read(catalogProvider).valueOrNull;
    final details = await ref.read(modelDetailsAssetProvider.future);
    final savedKeys = await ref.read(keyStoreProvider).savedProviderSlugs();
    final favorites =
        ref.read(favoritesProvider).valueOrNull ?? const <String>{};
    final entries = selectOpenCodeEntries(
      providers: ref.read(effectiveProvidersProvider),
      models: snapshot?.models ?? const [],
      detailsByDetailPath: details,
      savedKeySlugs: savedKeys,
      favoriteRowIds: favorites,
    );
    if (!navigator.mounted) return;
    if (entries.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text(StringsFa.exportOpenCodeNone)),
      );
      return;
    }
    final includeKeys = await showDialog<bool>(
      context: navigator.context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.exportOpenCode),
        content: const Text(StringsFa.exportOpenCodeWithKeysWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(StringsFa.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(StringsFa.exportOpenCodeWithKeys),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(StringsFa.exportOpenCodeEnv),
          ),
        ],
      ),
    );
    if (includeKeys == null) return;
    final config = buildOpenCodeConfig(
      entries,
      includeKeys: includeKeys,
      keysBySlug: includeKeys
          ? await ref.read(keyStoreProvider).exportAll()
          : const {},
    );
    final saved = await BackupFile.saveTextFile('opencode.json', config);
    if (!saved) {
      await Clipboard.setData(ClipboardData(text: config));
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved ? StringsFa.exportOpenCodeSaved : StringsFa.backupCopied,
        ),
      ),
    );
  }

  static Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    // The screen rebuilds while the database is read (a preference resolves,
    // a theme loads), so the context captured here is stale by the time the
    // future completes. The navigator and the messenger are the objects that
    // outlive a rebuild, and they are what the code below needs.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    String json;
    try {
      json = await ref.read(backupServiceProvider).export();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text(StringsFa.backupError)),
      );
      return;
    }

    // The preview is shown before the copy: the user reads how many probes
    // the file holds and that it holds no key, before it is on the clipboard
    // where it can no longer be read.
    final preview = describeBackup(json);
    if (!navigator.mounted) return;
    final confirmed = await showDialog<bool>(
      // The navigator's context outlives the screen's own: using the screen's
      // context after the await would be a use across an async gap.
      context: navigator.context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.exportHistory),
        content: Text('${StringsFa.backupPreviewIntro}\n${preview.summary}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(StringsFa.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(StringsFa.copy),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await Clipboard.setData(ClipboardData(text: json));
    messenger.showSnackBar(
      const SnackBar(content: Text(StringsFa.backupCopied)),
    );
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
      await _exportKeys(context, ref);
    }
  }

  /// Copies the stored keys to the clipboard as a plain-text dump.
  ///
  /// The dump is not a backup: it carries only the keys, so it can be pasted
  /// into the key field of the other device.
  static Future<void> _exportKeys(BuildContext context, WidgetRef ref) async {
    try {
      final json = await ref.read(backupServiceProvider).exportKeys();
      // The dump is the one thing in this app that is a key pasted into the
      // clipboard, so it is also the one thing that gets taken back out again.
      await ref.read(keyClipboardGuardProvider).copyAndClear(json);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsFa.backupCopiedWithClear)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(StringsFa.backupError)));
      }
    }
  }

  /// Asks for the backup passphrase; with [confirm] it must be typed twice.
  static Future<String?> _askPassphrase(
    BuildContext context, {
    required bool confirm,
  }) async {
    var first = '';
    var second = '';
    var error = '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text(StringsFa.backupPassphrase),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(StringsFa.backupPassphraseHint),
              const SizedBox(height: 12),
              TextField(
                obscureText: true,
                onChanged: (value) => first = value,
                decoration: const InputDecoration(
                  labelText: StringsFa.backupPassphrase,
                ),
              ),
              if (confirm)
                TextField(
                  obscureText: true,
                  onChanged: (value) => second = value,
                  decoration: const InputDecoration(
                    labelText: StringsFa.backupPassphraseConfirm,
                  ),
                ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  error,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(StringsFa.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (first.length < EncryptedBackup.minPassphraseLength) {
                  setState(() => error = StringsFa.backupPassphraseTooShort);
                  return;
                }
                if (confirm && first != second) {
                  setState(() => error = StringsFa.backupPassphraseMismatch);
                  return;
                }
                Navigator.of(dialogContext).pop(first);
              },
              child: const Text(StringsFa.continueLabel),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  /// Exports the full backup, keys included, encrypted to a file the user
  /// picks. The passphrase never leaves this dialog.
  static Future<void> _exportEncrypted(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final passphrase = await _askPassphrase(context, confirm: true);
    if (passphrase == null || !context.mounted) return;
    try {
      final envelope = await ref
          .read(backupServiceProvider)
          .exportEncrypted(passphrase);
      final now = DateTime.now();
      final stamp =
          '${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';
      final saved = await BackupFile.saveTextFile(
        'freellm-backup-$stamp.json',
        envelope,
      );
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(StringsFa.backupSavedToFile)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(StringsFa.backupError)));
      }
    }
  }

  /// Restores a backup file, asking for the passphrase when it is encrypted.
  static Future<void> _importFromFile(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(backupServiceProvider);
    final content = await BackupFile.openTextFile();
    if (content == null || content.trim().isEmpty) return;
    try {
      BackupImportResult? result;
      if (EncryptedBackup.isEncryptedBackup(content)) {
        if (!navigator.mounted) return;
        final passphrase = await _askPassphrase(
          navigator.context,
          confirm: false,
        );
        if (passphrase == null) return;
        result = await service.importEncrypted(content, passphrase);
      } else {
        result = await service.import(content);
      }
      final message = result.skippedProviderSlugs.isEmpty
          ? StringsFa.backupImported(result.probes)
          : '${StringsFa.backupImported(result.probes)}\n'
                '${StringsFa.backupKeysSkipped(result.skippedProviderSlugs)}';
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on FormatException {
      messenger.showSnackBar(
        const SnackBar(content: Text(StringsFa.backupWrongPassphrase)),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text(StringsFa.backupError)),
      );
    }
  }

  static Future<void> _import(BuildContext context, WidgetRef ref) async {
    // The text is kept in a plain variable: a controller would have to be
    // disposed when the dialog returns, while the dialog is still building
    // its exit animation.
    var pasted = '';
    final json = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.importBackup),
        content: TextField(
          onChanged: (value) => pasted = value,
          maxLines: 8,
          decoration: const InputDecoration(hintText: StringsFa.importHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(StringsFa.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(pasted),
            child: const Text(StringsFa.continueLabel),
          ),
        ],
      ),
    );
    if (json == null || json.trim().isEmpty) return;

    try {
      final result = await ref.read(backupServiceProvider).import(json);
      if (context.mounted) {
        final message = result.skippedProviderSlugs.isEmpty
            ? StringsFa.backupImported(result.probes)
            : '${StringsFa.backupImported(result.probes)}\n'
                  '${StringsFa.backupKeysSkipped(result.skippedProviderSlugs)}';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(StringsFa.backupError)));
      }
    }
  }

  static Future<void> _editProxy(BuildContext context, WidgetRef ref) async {
    final current = ref.read(proxyProvider);
    final controller = TextEditingController(text: current ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.httpProxy),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: StringsFa.proxyHint),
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
    await ref.read(proxyProvider.notifier).setProxy(value);
  }

  static Future<void> _editCustomDoh(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final current = ref.read(customDohProvider);
    final controller = TextEditingController(text: current ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.customDoh),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://example.com/dns-query',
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
    await ref.read(customDohProvider.notifier).setUrl(value);
  }

  static Future<void> _editMaskingThreshold(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final current = ref.read(redactionSettingsProvider);
    final controller = TextEditingController(text: '$current');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringsFa.maskingThreshold),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              StringsFa.maskingThresholdSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: StringsFa.maskingThreshold,
              ),
            ),
          ],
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
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) return;
    await ref.read(redactionSettingsProvider.notifier).setMinLength(parsed);
  }

  /// Asks what a wipe would remove, then does it only on a ticked confirmation.
  ///
  /// The preview is the honest part: the user reads the numbers of what is
  /// about to be deleted before they press the button that deletes it.
  static Future<void> _confirmDeleteAll(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            var confirmed = false;
            return FutureBuilder<DataWipeReport>(
              future: ref.read(dataWipeServiceProvider).preview(),
              builder: (builderContext, snapshot) {
                final report = snapshot.data;
                return AlertDialog(
                  title: const Text(StringsFa.deleteAllData),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(StringsFa.deleteAllDataWarning),
                      const SizedBox(height: 8),
                      if (report == null)
                        const LinearProgressIndicator()
                      else
                        Text(describeWipe(report)),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        value: confirmed,
                        onChanged: (value) =>
                            setDialogState(() => confirmed = value ?? false),
                        title: const Text(StringsFa.deleteAllDataConfirm),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text(StringsFa.cancel),
                    ),
                    FilledButton(
                      onPressed: !confirmed
                          ? null
                          : () async {
                              Navigator.of(dialogContext).pop();
                              await _deleteAll(context, ref);
                            },
                      child: const Text(StringsFa.deleteAllData),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  static Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final report = await ref.read(dataWipeServiceProvider).run();
    // The dashboard and every list read their numbers once: after a wipe
    // those numbers are all zero, so they are invalidated.
    ref.invalidate(savedKeyCountProvider);
    ref.invalidate(lastProbeProvider);
    ref.invalidate(liveModelCountProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StringsFa.deleteAllDataDone(report.total))),
      );
    }
  }

  static Future<void> _openRepo(WidgetRef ref) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    await launcher(Uri.parse(_repoUrl));
  }

  static Future<void> _openHealthSource(WidgetRef ref) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    await launcher(Uri.parse('https://llmlatency.dev/data'));
  }

  static void _set(WidgetRef ref, ThemeMode? mode) {
    if (mode == null) return;
    ref.read(themeModeProvider.notifier).setMode(mode);
  }
}

/// When each stored key was last used.
///
/// The row holds the moment and nothing else: a user who is about to hand the
/// phone to someone can see which keys are still live, and a reader of the
/// database learns nothing about the keys themselves.
class _KeyAuditCard extends StatelessWidget {
  const _KeyAuditCard({required this.entries});

  final List<KeyAuditEntry>? entries;

  @override
  Widget build(BuildContext context) {
    final rows = entries ?? const <KeyAuditEntry>[];
    if (rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(StringsFa.keyAuditEmpty),
      );
    }

    return Column(
      children: [
        for (final entry in rows)
          ListTile(
            dense: true,
            leading: const Icon(Icons.history, size: 18),
            title: Text(entry.slug),
            trailing: Text(faDigits(formatDate(entry.lastUsedAt))),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(StringsFa.keyAuditSubtitle),
        ),
      ],
    );
  }
}
