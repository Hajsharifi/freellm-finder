import 'package:flutter/material.dart';

import 'package:freellm_finder/features/common/placeholder_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// Providers list placeholder.
class ProvidersScreen extends StatelessWidget {
  const ProvidersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(title: StringsFa.providers);
  }
}
