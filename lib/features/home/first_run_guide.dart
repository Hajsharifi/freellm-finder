import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// The card that explains the app to someone who has just installed it.
///
/// The app has one job that needs explaining: a key is stored on the device, a
/// test finds out which models answer, and the first answer is the model to
/// start with. The card is shown until the first key is saved, so it never
/// blocks a user who already knows what they are doing.
class FirstRunGuide extends ConsumerWidget {
  const FirstRunGuide({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final keyCount = ref.watch(savedKeyCountProvider).valueOrNull ?? 0;
    // A saved key means the user has already been through the steps.
    if (keyCount > 0) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.rocket_launch_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    StringsFa.firstRunTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(StringsFa.firstRunStep1),
            const Text(StringsFa.firstRunStep2),
            const Text(StringsFa.firstRunStep3),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    StringsFa.privacyNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => context.go('/keys'),
                icon: const Icon(Icons.vpn_key_outlined, size: 18),
                label: const Text(StringsFa.manageKeys),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
