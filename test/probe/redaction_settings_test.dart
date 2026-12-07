import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/redaction_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('defaults to the shared threshold', () async {
    final settings = RedactionSettings();

    expect(settings.minLength, defaultRedactionMinLength);
  });

  test('keeps a stored threshold', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'redaction_min_length': 40,
    });

    final settings = RedactionSettings();
    await settings.load();

    expect(settings.minLength, 40);
  });

  test('clamps a threshold outside the allowed range', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'redaction_min_length': 5,
    });
    final tooShort = RedactionSettings();
    await tooShort.load();
    expect(tooShort.minLength, minRedactionMinLength);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'redaction_min_length': 500,
    });
    final tooLong = RedactionSettings();
    await tooLong.load();
    expect(tooLong.minLength, maxRedactionMinLength);
  });

  test('stores a new threshold', () async {
    final settings = RedactionSettings();
    await settings.load();

    await settings.setMinLength(48);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('redaction_min_length'), 48);
    expect(settings.minLength, 48);
  });
}
