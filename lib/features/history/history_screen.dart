import 'package:flutter/material.dart';

import 'package:freellm_finder/features/common/placeholder_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// Probe history placeholder.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(title: StringsFa.history);
  }
}
