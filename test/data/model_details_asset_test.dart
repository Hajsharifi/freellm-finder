import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled model details load and contain known models', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final details = await container.read(modelDetailsAssetProvider.future);

    expect(details, isNotEmpty);
    expect(details.length, greaterThan(200));

    final sample = details['/models/google-gemini/gemini-4-hydrogen'];
    expect(sample, isNotNull);
    expect(sample!.modelId, 'gemini-4-hydrogen');
    expect(sample.baseUrl, contains('generativelanguage'));
  });
}
