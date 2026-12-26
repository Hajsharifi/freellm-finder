import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/keys/biometric_gate.dart';
import 'package:freellm_finder/keys/secure_window.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/features/common/custom_provider_badge.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/fa_digits.dart';
import 'package:freellm_finder/utils/formatters.dart';
import 'package:freellm_finder/utils/key_health.dart';

/// Manage per-provider API keys.
///
/// Stored values are never read back into the UI: the fields always start
/// empty and only a "saved" indicator reveals that a key exists.
class KeysScreen extends ConsumerWidget {
  const KeysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(catalogProvider);
    final savedAsync = ref.watch(savedKeysProvider);
    final providers = ref.watch(effectiveProvidersProvider);
    final locked = ref.watch(keysLockedProvider);
    final health = keyHealthByProvider(
      ref.watch(usageSamplesProvider).valueOrNull ?? const [],
      now: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.apiKeys)),
      // The whole screen is wrapped: the lock and the list both must not end
      // up in a screenshot or in the recents thumbnail.
      body: _SecureKeysWindow(
        child: locked
            ? _LockedBody(onUnlock: () => _unlock(ref))
            : _buildBody(
                context,
                ref,
                snapshotAsync: snapshotAsync,
                providers: providers,
                savedKeys: savedAsync.valueOrNull ?? const <String>{},
                health: health,
              ),
      ),
    );
  }

  /// Asks for the biometric check and drops the lock when it passes.
  Future<void> _unlock(WidgetRef ref) async {
    final gate = ref.read(biometricGateProvider);
    if (!await gate.availability()) {
      // No biometric on this device: nothing to check, so the screen opens
      // rather than locking the user out of the keys they already stored.
      ref.read(keysLockedProvider.notifier).state = false;
      return;
    }
    final passed = await gate.prompt();
    ref.read(keysLockedProvider.notifier).state = !passed;
  }

  /// Builds the key list.
  ///
  /// The list comes from [effectiveProvidersProvider], so a user-defined
  /// provider can hold a key too and stays visible when the bundled catalog
  /// fails to load.
  Widget _buildBody(
    BuildContext context,
    WidgetRef ref, {
    required AsyncValue<CatalogSnapshot> snapshotAsync,
    required List<ProviderInfo> providers,
    required Set<String> savedKeys,
    required Map<String, KeyHealth> health,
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

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: providers.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return const _SecurityNote();
        final provider = providers[index - 1];
        return _ProviderKeyCard(
          key: ValueKey(provider.slug),
          provider: provider,
          hasSavedKey: savedKeys.contains(provider.slug),
          health: health[provider.slug],
        );
      },
    );
  }
}

class _ProviderKeyCard extends ConsumerStatefulWidget {
  const _ProviderKeyCard({
    super.key,
    required this.provider,
    required this.hasSavedKey,
    this.health,
  });

  final ProviderInfo provider;
  final bool hasSavedKey;

  /// Locally observed health of the saved key, when any probe succeeded.
  final KeyHealth? health;

  @override
  ConsumerState<_ProviderKeyCard> createState() => _ProviderKeyCardState();
}

class _ProviderKeyCardState extends ConsumerState<_ProviderKeyCard> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      _showMessage(StringsFa.keyRequired);
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(keyStoreProvider).save(widget.provider.slug, value);
      // Never keep the secret in the widget tree after saving.
      _controller.clear();
      ref.invalidate(savedKeysProvider);
      _showMessage(StringsFa.keySaved);
    } catch (_) {
      _showMessage(StringsFa.keySaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    try {
      await ref.read(keyStoreProvider).delete(widget.provider.slug);
      _controller.clear();
      ref.invalidate(savedKeysProvider);
      _showMessage(StringsFa.keyDeleted);
    } catch (_) {
      _showMessage(StringsFa.keyDeleteError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openKeyPage() async {
    final url = widget.provider.apiKeyUrl;
    if (url == null) return;
    final launcher = ref.read(externalUrlLauncherProvider);
    final opened = await launcher(Uri.parse(url));
    if (!opened && mounted) {
      _showMessage(StringsFa.openLinkError);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = widget.provider;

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
              ],
            ),
            if (widget.hasSavedKey) ...[
              const SizedBox(height: 4),
              Text(
                widget.health?.hasData ?? false
                    ? faDigits(
                        StringsFa.keyHealthLine(
                          formatDateTime(widget.health!.lastSuccessAt),
                          widget.health!.requestsToday,
                        ),
                      )
                    : StringsFa.keyHealthNone,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: StringsFa.apiKey,
                hintText: StringsFa.apiKeyHint,
                prefixIcon: Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text(StringsFa.save),
                ),
                TextButton.icon(
                  onPressed: _busy || !widget.hasSavedKey ? null : _delete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text(StringsFa.delete),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => context.push(
                            '/live/provider/${Uri.encodeComponent(provider.slug)}',
                          ),
                  icon: const Icon(Icons.bolt, size: 18),
                  label: const Text(StringsFa.testThisProvider),
                ),
                if (provider.apiKeyUrl != null)
                  TextButton.icon(
                    onPressed: _busy ? null : _openKeyPage,
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text(StringsFa.getApiKey),
                  ),
              ],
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

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              StringsFa.keysSecurityNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
              Icons.key_off_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.keysEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              StringsFa.keysEmptyHint,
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
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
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

/// The body of the keys screen while the biometric lock holds it.
///
/// The lock is not a secret: it says what it wants and what it is protecting,
/// so a user who borrowed the phone knows why the list is hidden.
/// Keeps the keys screen out of screenshots and the recents thumbnail.
///
/// The window is secured while the screen is open and released when it
/// closes: a flag left on would stop the user from screenshotting anything
/// else in the app, which is not what they asked for.
class _SecureKeysWindow extends StatefulWidget {
  const _SecureKeysWindow({required this.child});

  final Widget child;

  @override
  State<_SecureKeysWindow> createState() => _SecureKeysWindowState();
}

class _SecureKeysWindowState extends State<_SecureKeysWindow> {
  @override
  void initState() {
    super.initState();
    const SecureWindow.platform().setSecure(true);
  }

  @override
  void dispose() {
    const SecureWindow.platform().setSecure(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LockedBody extends StatelessWidget {
  const _LockedBody({required this.onUnlock});

  final Future<void> Function() onUnlock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.biometricLock,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              StringsFa.biometricLockSubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onUnlock,
              icon: const Icon(Icons.fingerprint),
              label: const Text(StringsFa.biometricUnlock),
            ),
          ],
        ),
      ),
    );
  }
}
