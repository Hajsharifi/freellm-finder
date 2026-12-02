import 'package:flutter/material.dart';

import 'package:freellm_finder/features/common/placeholder_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// API keys placeholder.
class KeysScreen extends StatelessWidget {
  const KeysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(title: StringsFa.apiKeys);
  }
}
