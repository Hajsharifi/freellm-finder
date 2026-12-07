import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';

/// One destination of the bottom navigation.
class ShellDestination {
  const ShellDestination({
    required this.path,
    required this.label,
    required this.icon,
  });

  /// The route of the destination.
  final String path;

  /// The Persian label under the icon.
  final String label;

  /// The icon of the destination.
  final IconData icon;
}

/// The four top-level destinations of the app, in navigation order.
const List<ShellDestination> shellDestinations = <ShellDestination>[
  ShellDestination(
    path: '/',
    label: StringsFa.home,
    icon: Icons.home_outlined,
  ),
  ShellDestination(
    path: '/live',
    label: StringsFa.liveShort,
    icon: Icons.bolt_outlined,
  ),
  ShellDestination(
    path: '/keys',
    label: StringsFa.keysShort,
    icon: Icons.vpn_key_outlined,
  ),
  ShellDestination(
    path: '/more',
    label: StringsFa.more,
    icon: Icons.more_horiz,
  ),
];

/// The shell around the four top-level destinations.
///
/// The shell owns the bottom navigation; the routed page is its body. A page
/// outside the shell (a model detail, the settings) replaces the whole shell,
/// so the bar never shows a destination that is not on screen.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.child,
  });

  /// The path of the page that is on screen.
  final String location;

  /// The routed page.
  final Widget child;

  /// The index of the destination that matches [location].
  int get selectedIndex {
    for (var index = 0; index < shellDestinations.length; index++) {
      final path = shellDestinations[index].path;
      final matches = path == '/'
          ? location == '/'
          : location == path || location.startsWith('$path/');
      if (matches) return index;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        // The indicator follows the finger with a short, decisive movement:
        // the bar is the app's main wayfinding, so it must feel immediate.
        animationDuration: const Duration(milliseconds: 220),
        onDestinationSelected: (index) {
          if (index == selectedIndex) return;
          context.go(shellDestinations[index].path);
        },
        destinations: [
          for (final destination in shellDestinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              label: destination.label,
              tooltip: destination.label,
            ),
        ],
      ),
    );
  }
}
