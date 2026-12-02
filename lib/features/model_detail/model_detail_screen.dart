import 'package:flutter/material.dart';

import 'package:freellm_finder/features/common/placeholder_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// Model detail placeholder. The full detail view is built in a later task.
class ModelDetailScreen extends StatelessWidget {
  const ModelDetailScreen({super.key, required this.rowId});

  final String rowId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: StringsFa.modelDetail,
      subtitle: rowId,
    );
  }
}
