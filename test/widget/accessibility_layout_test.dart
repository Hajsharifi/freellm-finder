import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/features/keys/keys_screen.dart';
import 'package:freellm_finder/features/settings/settings_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// Layout guard instead of golden files: goldens differ between the Linux
/// and macOS CI runners, but an overflow at large font scale, in RTL, in
/// the dark theme is a real bug on every platform.
Widget _app(Widget home) {
  return ProviderScope(
    child: MaterialApp(
      theme: ThemeData.dark(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
      ),
      home: home,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('settings renders RTL, dark, at double font size', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(StringsFa.settings), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(StringsFa.exportOpenCode),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    expect(find.text(StringsFa.exportOpenCode), findsOneWidget);
  });

  testWidgets('locked keys screen renders RTL, dark, at double font size', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const KeysScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(StringsFa.apiKeys), findsOneWidget);
  });
}
