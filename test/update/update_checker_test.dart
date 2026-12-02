import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:freellm_finder/update/update_checker.dart';

void main() {
  test('isVersionNewer compares semantic versions', () {
    expect(isVersionNewer('1.1.0', '1.0.0'), isTrue);
    expect(isVersionNewer('1.0.1', '1.0.0'), isTrue);
    expect(isVersionNewer('2.0.0', '1.9.9'), isTrue);
    expect(isVersionNewer('1.0.0', '1.0.0'), isFalse);
    expect(isVersionNewer('1.0.0', '1.1.0'), isFalse);
  });

  test('checkForUpdate parses the latest release', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'tag_name': 'v1.2.0',
          'html_url':
              'https://github.com/Hajsharifi/freellm-finder/releases/tag/v1.2.0',
        }),
        200,
      );
    });

    final info = await checkForUpdate(currentVersion: '1.0.0', client: client);

    expect(info, isNotNull);
    expect(info!.latestVersion, '1.2.0');
    expect(info.isNewer, isTrue);
    expect(info.releaseUrl, contains('v1.2.0'));
  });

  test('checkForUpdate returns null on a non-200 response', () async {
    final client = MockClient((_) async => http.Response('nope', 404));

    expect(
      await checkForUpdate(currentVersion: '1.0.0', client: client),
      isNull,
    );
  });
}
