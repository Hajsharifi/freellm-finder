import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/network/doh_settings.dart';
import 'package:freellm_finder/network/proxy_settings.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('setProxy persists and clears the proxy', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(proxyProvider.notifier).setProxy('127.0.0.1:8080');
    expect(container.read(proxyProvider), '127.0.0.1:8080');

    await container.read(proxyProvider.notifier).setProxy('');
    expect(container.read(proxyProvider), isNull);
  });

  test('setEnabled persists the DoH toggle', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(dohProvider.notifier).setEnabled(true);
    expect(container.read(dohProvider), isTrue);

    await container.read(dohProvider.notifier).setEnabled(false);
    expect(container.read(dohProvider), isFalse);
  });
}
