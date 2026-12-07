import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/features/capability/capability_section.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/capability_service.dart';
import 'package:freellm_finder/providers.dart';

const String _rowId = '/models/openrouter/model-a';

const FreeModel _model = FreeModel(
  rowId: _rowId,
  providerSlug: 'openrouter',
  providerName: 'OpenRouter',
  displayName: 'Model A',
  detailPath: _rowId,
  modalities: <String>{'text'},
  noCreditCard: true,
  verified: true,
  free: true,
  statusText: 'Online',
);

const ModelDetail _detail = ModelDetail(
  modelId: 'model-a',
  baseUrl: 'https://openrouter.ai/api/v1',
  apiFormat: 'OpenAI Chat Completions',
);

const ProviderInfo _provider = ProviderInfo(
  slug: 'openrouter',
  name: 'OpenRouter',
  baseUrl: 'https://openrouter.ai/api/v1',
  status: 'Operational',
  freeModelsCount: 20,
  verifiedProtocols: <String>['OpenAI Chat Completions'],
);

/// A runner that records the call and hands the results back to the test.
class _FakeCapabilityRunner implements CapabilityRunner {
  int calls = 0;
  String? lastRowId;
  String? lastModelId;
  String? lastBaseUrl;

  @override
  Future<List<CapabilityResult>> run({
    required String rowId,
    required ProviderInfo? provider,
    required String providerSlug,
    required String baseUrl,
    required String modelId,
    required String apiFormat,
  }) async {
    calls++;
    lastRowId = rowId;
    lastModelId = modelId;
    lastBaseUrl = baseUrl;
    return const <CapabilityResult>[
      CapabilityResult(capability: Capability.text, ok: true),
      CapabilityResult(
        capability: Capability.jsonMode,
        ok: false,
        detail: 'حالت JSON پشتیبانی نمی‌شود',
      ),
    ];
  }
}

Widget _app({
  required CapabilityRunner runner,
  Map<Capability, CapabilityResult> stored =
      const <Capability, CapabilityResult>{},
}) {
  return ProviderScope(
    overrides: [
      capabilityServiceProvider.overrideWithValue(runner),
      capabilityResultsProvider.overrideWith((ref, rowId) async => stored),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: CapabilitySection(
          rowId: _rowId,
          model: _model,
          detail: _detail,
          provider: _provider,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows a chip for every capability', (tester) async {
    await tester.pumpWidget(_app(runner: _FakeCapabilityRunner()));
    await tester.pump();

    for (final capability in Capability.values) {
      expect(
        find.text(StringsFa.capabilityLabel(capability)),
        findsOneWidget,
      );
    }
    expect(
      find.widgetWithText(OutlinedButton, StringsFa.capabilityTest),
      findsOneWidget,
    );
  });

  testWidgets('shows the result of a stored run', (tester) async {
    await tester.pumpWidget(
      _app(
        runner: _FakeCapabilityRunner(),
        stored: const <Capability, CapabilityResult>{
          Capability.text: CapabilityResult(
            capability: Capability.text,
            ok: true,
          ),
          Capability.jsonMode: CapabilityResult(
            capability: Capability.jsonMode,
            ok: false,
            detail: 'حالت JSON پشتیبانی نمی‌شود',
          ),
        },
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });

  testWidgets('runs the capability test when the button is tapped',
      (tester) async {
    final runner = _FakeCapabilityRunner();

    await tester.pumpWidget(_app(runner: runner));
    await tester.pump();

    expect(find.byIcon(Icons.check_circle), findsNothing);

    final button =
        find.widgetWithText(OutlinedButton, StringsFa.capabilityTest);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump();

    expect(runner.calls, 1);
    expect(runner.lastRowId, _rowId);
    expect(runner.lastModelId, 'model-a');
    expect(runner.lastBaseUrl, 'https://openrouter.ai/api/v1');

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });
}
