import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/app.dart';
import 'package:freellm_finder/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();

  // Opens the cache and refreshes the catalog without blocking first paint.
  // [CatalogRepository.refresh] already falls back to cached/asset data, so a
  // failure here only means the UI keeps showing whatever is cached.
  unawaited(container.read(catalogRefreshProvider.future));

  // The versions before v0.6.2 kept the raw response body of a failed probe,
  // and a provider can put the submitted key into its answer. The old rows are
  // scrubbed once, in the background, so a credential cannot stay in the
  // history and in the backup.
  unawaited(container.read(historySanitizerProvider.future));

  // Secure provider/key sync with his own server, when configured.
  unawaited(container.read(syncServiceProvider).syncOnLaunch());

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const FreeLlmFinderApp(),
    ),
  );
}
