import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  unawaited(_warmUpCatalog(container));

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const FreeLlmFinderApp(),
    ),
  );
}

/// Opens the cache and refreshes the catalog without blocking first paint.
///
/// [CatalogRepository.refresh] already falls back to cached/asset data, so a
/// failure here only means the UI keeps showing whatever is cached.
Future<void> _warmUpCatalog(ProviderContainer container) async {
  try {
    await container.read(catalogRepositoryProvider).refresh();
  } catch (_) {
    // Ignore: the repository degrades gracefully on its own.
  }
}
