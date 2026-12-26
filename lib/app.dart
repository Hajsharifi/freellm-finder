import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/features/compare/compare_screen.dart';
import 'package:freellm_finder/features/custom_provider/custom_provider_form_screen.dart';
import 'package:freellm_finder/features/diagnostics/network_diagnostics_screen.dart';
import 'package:freellm_finder/features/history/history_screen.dart';
import 'package:freellm_finder/features/home/home_screen.dart';
import 'package:freellm_finder/features/keys/keys_screen.dart';
import 'package:freellm_finder/features/live/live_models_screen.dart';
import 'package:freellm_finder/features/live/single_provider_test_screen.dart';
import 'package:freellm_finder/features/model_detail/model_detail_screen.dart';
import 'package:freellm_finder/features/more/more_screen.dart';
import 'package:freellm_finder/features/providers/providers_screen.dart';
import 'package:freellm_finder/features/settings/settings_screen.dart';
import 'package:freellm_finder/features/shell/app_shell.dart';
import 'package:freellm_finder/features/usage/usage_screen.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

/// Application router. Kept in a provider so it is created once and disposed
/// with the app's provider container.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      // The four top-level destinations share one shell, so the bottom
      // navigation stays on screen while the user moves between them. Every
      // other page is a full screen on its own.
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/live',
            builder: (context, state) => LiveModelsScreen(
              autoRun: state.uri.queryParameters['run'] == '1',
            ),
          ),
          GoRoute(
            path: '/keys',
            builder: (context, state) => const KeysScreen(),
          ),
          GoRoute(
            path: '/more',
            builder: (context, state) => const MoreScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/live/provider/:slug',
        builder: (context, state) => SingleProviderTestScreen(
          slug: Uri.decodeComponent(state.pathParameters['slug'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/model/:rowId',
        builder: (context, state) => ModelDetailScreen(
          rowId: Uri.decodeComponent(state.pathParameters['rowId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/providers',
        builder: (context, state) => const ProvidersScreen(),
      ),
      GoRoute(
        path: '/providers/custom',
        builder: (context, state) => const CustomProviderFormScreen(),
      ),
      GoRoute(
        path: '/providers/custom/:slug',
        builder: (context, state) => CustomProviderFormScreen(
          slug: Uri.decodeComponent(state.pathParameters['slug'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/diagnostics',
        builder: (context, state) => const NetworkDiagnosticsScreen(),
      ),
      GoRoute(
        path: '/usage',
        builder: (context, state) => const UsageScreen(),
      ),
      GoRoute(
        path: '/compare',
        builder: (context, state) => const CompareScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Root widget: Persian RTL Material 3 app with go_router navigation.
class FreeLlmFinderApp extends ConsumerWidget {
  const FreeLlmFinderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: StringsFa.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: themeMode,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// Material 3 theme tuned for the Persian RTL catalog UI.
ThemeData buildAppTheme([Brightness brightness = Brightness.light]) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF0F766E),
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Vazirmatn',
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );
}
