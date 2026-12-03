import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/app_version.dart';
import 'package:freellm_finder/features/settings/settings_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('selecting dark mode updates the theme mode', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.themeSystem), findsOneWidget);
    expect(find.text(StringsFa.themeLight), findsOneWidget);
    expect(find.text(StringsFa.themeDark), findsOneWidget);

    await tester.tap(find.text(StringsFa.themeDark));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('shows the proxy setting', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.httpProxy), findsOneWidget);
    expect(find.text(StringsFa.proxyNone), findsOneWidget);
  });

  testWidgets('shows the app version in the about section', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(StringsFa.about),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text(StringsFa.about), findsOneWidget);
    expect(find.text(appVersion), findsOneWidget);
  });
}
