import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('cleartext is off globally and scoped by the security config', () {
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(
      manifest,
      contains(
          'android:networkSecurityConfig="@xml/network_security_config"'),
    );
    final config = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();
    expect(config, contains('<base-config cleartextTrafficPermitted="false"'));
    expect(config, contains('>localhost</domain>'));
    expect(config, contains('>127.0.0.1</domain>'));
  });

  test('Android backup cannot carry the stored keys off the device', () {
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(
      manifest,
      contains('android:fullBackupContent="@xml/backup_rules"'),
    );
    final rules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    expect(rules, contains('<cloud-backup>'));
    expect(rules, contains('<device-transfer>'));
    expect(rules, contains('<exclude domain="sharedpref" path="." />'));
  });
}
