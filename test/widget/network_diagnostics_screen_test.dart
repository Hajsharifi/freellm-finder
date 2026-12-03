import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/features/diagnostics/network_diagnostics_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

void main() {
  testWidgets('renders the diagnostics screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: NetworkDiagnosticsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.networkDiagnostics), findsOneWidget);
    expect(find.text(StringsFa.diagRun), findsOneWidget);
    expect(find.text(StringsFa.diagIntro), findsOneWidget);
  });
}
