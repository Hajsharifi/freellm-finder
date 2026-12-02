import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('shows the app version in the about section', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'FreeLLM Finder',
      packageName: 'com.freellm.finder',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.about), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
  });
}
