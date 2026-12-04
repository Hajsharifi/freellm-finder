import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'the main Android manifest permits cleartext traffic for local endpoints',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    expect(manifest, contains('android:usesCleartextTraffic="true"'));
  });
}
