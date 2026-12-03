import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('main Android manifest declares the INTERNET permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml');

    expect(manifest.existsSync(), isTrue);
    expect(
      manifest.readAsStringSync(),
      contains('android.permission.INTERNET'),
      reason: 'Flutter only adds INTERNET to the debug/profile manifests, so '
          'release builds have no network access unless the main manifest '
          'declares it too.',
    );
  });
}
