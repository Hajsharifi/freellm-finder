import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/data/sources/model_detail_source.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_service.dart';
import 'package:freellm_finder/probe/provider_probe_service.dart';

const _detailHtml = '''
<section class="api-details">
  <div class="api-details-grid">
    <div class="api-detail">
      <span>Base URL</span>
      <div class="api-detail-value">
        <code>https://openrouter.ai/api/v1</code>
      </div>
    </div>
    <div class="api-detail">
      <span>Model ID</span>
      <div class="api-detail-value">
        <code>baidu/ernie-5.5-flash-preview:free</code>
      </div>
    </div>
    <div class="api-detail">
      <span>API format</span>
      <strong>OpenAI Chat Completions</strong>
    </div>
  </div>
</section>
''';

const _okResult = ProbeResult(
  ok: true,
  message: StringsFa.probeSuccess,
  latency: Duration(milliseconds: 120),
);

const _provider = ProviderInfo(
  slug: 'openrouter',
  name: 'OpenRouter',
  baseUrl: 'https://openrouter.ai/api/v1',
  status: 'Operational',
  freeModelsCount: 10,
  verifiedProtocols: ['OpenAI Chat Completions'],
);

/// Fake [ProbeRunner] that records call order and concurrency.
class _FakeProbeRunner implements ProbeRunner {
  _FakeProbeRunner(this.handler);

  final Future<ProbeResult> Function(FreeModel model, ModelDetail detail)
      handler;

  final List<String> order = <String>[];
  final List<ModelDetail> details = <ModelDetail>[];
  int _active = 0;
  int maxActive = 0;

  @override
  Future<ProbeResult> runProbe(FreeModel model, ModelDetail detail) async {
    _active++;
    if (_active > maxActive) maxActive = _active;
    order.add(model.rowId);
    details.add(detail);
    try {
      return await handler(model, detail);
    } finally {
      _active--;
    }
  }
}

FreeModel _model({
  required String rowId,
  String providerSlug = 'openrouter',
  String displayName = 'Model',
  int? score,
  String? detailPath,
}) {
  return FreeModel(
    rowId: rowId,
    providerSlug: providerSlug,
    providerName: 'OpenRouter',
    displayName: displayName,
    detailPath: detailPath ?? '/models/$providerSlug/$rowId',
    score: score,
    modalities: const {'text'},
    noCreditCard: true,
    verified: true,
    free: true,
    statusText: 'Online',
  );
}

ProviderProbeService _service(
  _FakeProbeRunner runner, {
  Future<String> Function(String url)? loader,
}) {
  return ProviderProbeService(
    probeRunner: runner,
    detailLoader: loader ?? (_) async => _detailHtml,
  );
}

void main() {
  test('selects half of the provider models, highest score first', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final models = [
      _model(rowId: 'a', displayName: 'A', score: 10),
      _model(rowId: 'b', displayName: 'B', score: 50),
      _model(rowId: 'c', displayName: 'C', score: 30),
      _model(rowId: 'd', displayName: 'D', score: 40),
      _model(rowId: 'e', displayName: 'E', score: 20),
      _model(rowId: 'f', displayName: 'F', score: 60),
      _model(
        rowId: 'other',
        providerSlug: 'gemini',
        displayName: 'Other',
        score: 99,
      ),
    ];

    final summary = await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(summary.total, 3);
    expect(runner.order, ['f', 'b', 'd']);
  });

  test('caps the selection at ten models', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final models = List.generate(
      30,
      (index) => _model(
        rowId: 'm$index',
        displayName: 'M$index',
        score: index,
      ),
    );

    final summary = await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(summary.total, 10);
    expect(runner.order.first, 'm29');
    expect(runner.order.last, 'm20');
  });

  test('sorts models without a score last', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final models = [
      _model(rowId: 'z', displayName: 'Z'),
      _model(rowId: 'a', displayName: 'A'),
      _model(rowId: 'm', displayName: 'M'),
      _model(rowId: 'b', displayName: 'B'),
      _model(rowId: 'high', displayName: 'High', score: 30),
      _model(rowId: 'mid', displayName: 'Mid', score: 20),
    ];

    await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(runner.order, ['high', 'mid', 'a']);
  });

  test('runs probes sequentially', () async {
    final runner = _FakeProbeRunner((_, __) async {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      return _okResult;
    });
    final models = List.generate(
      4,
      (index) => _model(rowId: 'm$index', score: index),
    );

    await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(runner.maxActive, 1);
    expect(runner.order, ['m3', 'm2']);
  });

  test('stops early on a 429 and marks the summary', () async {
    final runner = _FakeProbeRunner((model, _) async {
      if (model.rowId == 'm4') {
        return const ProbeResult(
          ok: false,
          message: StringsFa.probeRateLimited,
          latency: Duration.zero,
          httpStatus: 429,
        );
      }
      return _okResult;
    });
    final models = List.generate(
      6,
      (index) => _model(rowId: 'm$index', score: index),
    );

    final summary = await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(summary.stoppedEarly, isTrue);
    expect(summary.total, 2);
    expect(runner.order, ['m5', 'm4']);
  });

  test('uses the provider base URL when the model has no detail path',
      () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    var loaderCalls = 0;
    final service = _service(
      runner,
      loader: (_) async {
        loaderCalls++;
        return _detailHtml;
      },
    );
    final model = _model(rowId: 'row-1', detailPath: '', score: 10);

    final summary = await service.runProviderProbe(
      provider: _provider,
      models: [model],
    );

    expect(loaderCalls, 0);
    expect(summary.total, 1);
    expect(runner.details.single.modelId, 'row-1');
    expect(runner.details.single.baseUrl, 'https://openrouter.ai/api/v1');
    expect(runner.details.single.apiFormat, 'OpenAI Chat Completions');
  });

  test('infers the API format for fallback details', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final service = _service(runner);

    await service.runProviderProbe(
      provider: const ProviderInfo(
        slug: 'google-gemini',
        name: 'Gemini',
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
        status: 'Operational',
        freeModelsCount: 1,
        verifiedProtocols: ['Gemini generateContent'],
      ),
      models: [
        _model(
          rowId: 'gemini-row',
          providerSlug: 'google-gemini',
          detailPath: '',
          score: 20,
        ),
      ],
    );
    expect(runner.details.last.apiFormat, 'Gemini generateContent');

    await service.runProviderProbe(
      provider: const ProviderInfo(
        slug: 'cohere',
        name: 'Cohere',
        baseUrl: 'https://api.cohere.com/v2',
        status: 'Operational',
        freeModelsCount: 1,
        verifiedProtocols: ['Cohere v2'],
      ),
      models: [
        _model(
          rowId: 'cohere-row',
          providerSlug: 'cohere',
          detailPath: '',
          score: 10,
        ),
      ],
    );
    expect(runner.details.last.apiFormat, 'Cohere v2');
  });

  test('reports a missing base URL when there is no detail path', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final model = _model(rowId: 'row-1', detailPath: '', score: 10);

    final summary = await _service(runner).runProviderProbe(
      provider: const ProviderInfo(
        slug: 'openrouter',
        name: 'OpenRouter',
        status: 'Operational',
        freeModelsCount: 1,
        verifiedProtocols: [],
      ),
      models: [model],
    );

    expect(summary.outcomes.single.result.stage, ProbeStage.detail);
    expect(summary.outcomes.single.result.message, StringsFa.baseUrlMissing);
    expect(runner.order, isEmpty);
  });

  test('a detail load failure is recorded and the batch continues', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final service = _service(
      runner,
      loader: (url) async {
        if (url.contains('bad')) throw Exception('network down');
        return _detailHtml;
      },
    );
    final models = [
      _model(rowId: 'bad', score: 40),
      _model(rowId: 'good', score: 30),
      _model(rowId: 'third', score: 20),
      _model(rowId: 'fourth', score: 10),
    ];

    final summary = await service.runProviderProbe(
      provider: _provider,
      models: models,
    );

    expect(summary.total, 2);
    expect(summary.outcomes.first.result.stage, ProbeStage.detail);
    expect(
      summary.outcomes.first.result.message,
      StringsFa.detailFetchFailed,
    );
    expect(
      summary.outcomes.first.result.technicalDetail,
      contains('Exception'),
    );
    expect(summary.outcomes.last.result.ok, isTrue);
    expect(runner.order, ['good']);
  });

  test('returns an empty summary when the provider has no models', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);

    final summary = await _service(runner).runProviderProbe(
      provider: _provider,
      models: const [],
    );

    expect(summary.total, 0);
    expect(summary.outcomes, isEmpty);
    expect(summary.stoppedEarly, isFalse);
    expect(runner.order, isEmpty);
  });

  test('reports progress after each model', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final progress = <String>[];
    final models = List.generate(
      4,
      (index) => _model(rowId: 'm$index', score: index),
    );

    await _service(runner).runProviderProbe(
      provider: _provider,
      models: models,
      onProgress: (done, total) => progress.add('$done/$total'),
    );

    expect(progress, ['1/2', '2/2']);
  });

  test('a provider base URL override wins over the bundled detail', () async {
    final runner = _FakeProbeRunner((_, __) async => _okResult);
    final models = [_model(rowId: 'a', displayName: 'A', score: 10)];
    final service = ProviderProbeService(
      probeRunner: runner,
      detailLoader: (_) async => _detailHtml,
      bundledDetails: () async => <String, ModelDetail>{
        '/models/openrouter/a': const ModelDetail(
          modelId: 'baidu/ernie-5.5-flash-preview:free',
          baseUrl: 'https://openrouter.ai/api/v1',
          apiFormat: 'OpenAI Chat Completions',
        ),
      },
    );
    final overrideProvider =
        _provider.copyWith(baseUrl: 'https://proxy.example.com/v1');

    await service.runProviderProbe(
      provider: overrideProvider,
      models: models,
    );

    expect(runner.details.single.baseUrl, 'https://proxy.example.com/v1');
    expect(
      runner.details.single.modelId,
      'baidu/ernie-5.5-flash-preview:free',
    );
  });
}
