import 'package:flutter/material.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';

/// The badge that marks a user-defined provider.
///
/// It is used wherever a provider is listed, so a custom provider always
/// looks the same next to its name.
class CustomProviderBadge extends StatelessWidget {
  const CustomProviderBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.edit_note,
            size: 16,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            StringsFa.customProviderStatus,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onTertiaryContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
