import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/all_keys_probe_service.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import '../probe/fake_http_client_adapter.dart';

class _FakeDiscovery implements ModelDiscoveryService {
  _FakeDiscovery(this.results);

  final Map<String, DiscoveryResult> results;

  @override
  Future<DiscoveryResult> discover(
    ProviderInfo provider,
    ProbeAuth auth,
  ) async {
    return results[provider.slug] ?? const DiscoveryResult(models: []);
  }
}

class _FakeProbe implements ModelProbe {
  _FakeProbe(this.results);

  final Map<String, ProbeResult> results;
  final List<String> probed = <String>[];

  @override
  Future<ProbeResult> probe({
    required ProviderInfo provider,
    required String modelId,
    required ProbeAuth auth,
  }) async {
    probed.add(modelId);
    return results[modelId] ??
        const ProbeResult(
          ok: true,
          message: 'ok',
          latency: Duration(milliseconds: 10),
        );
  }
}

class _FakeKeys implements KeyStore {
  _FakeKeys(this.keys);

  final Map<String, String> keys;

  @override
  Future<String?> read(String providerSlug) async => keys[providerSlug];

  @override
  Future<void> save(String providerSlug, String key) async {
    keys[providerSlug] = key;
  }

  @override
  Future<void> delete(String providerSlug) async {
    keys.remove(providerSlug);
  }

  @override
  Future<Set<String>> savedProviderSlugs() async => keys.keys.toSet();

  @override
  Future<Map<String, String>> exportAll() async => Map.of(keys);
}

ProviderInfo _provider(
  String slug, {
  bool requiresKey = true,
  bool isCustom = false,
  List<String> modelIds = const <String>[],
}) {
  return ProviderInfo(
    slug: slug,
    name: slug,
    baseUrl: 'https://example.com/v1',
    status: 'Operational',
    freeModelsCount: 0,
    verifiedProtocols: const <String>[],
    requiresKey: requiresKey,
    isCustom: isCustom,
    modelIds: modelIds,
  );
}

/// A probe that waits, so provider overlap can be measured.
class _SlowProbe implements ModelProbe {
  _SlowProbe(this.onProbe);

  final Future<void> Function() onProbe;

  @override
  Future<ProbeResult> probe({
    required ProviderInfo provider,
    required String modelId,
    required ProbeAuth auth,
  }) async {
    await onProbe();
    return const ProbeResult(
      ok: true,
      message: 'ok',
      latency: Duration(milliseconds: 30),
    );
  }
}

void main() {
  test('a custom provider probes at most ten models', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': DiscoveryResult(
        models: List<DiscoveredModel>.generate(
          12,
          (index) => DiscoveredModel(id: 'model-$index'),
        ),
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    expect(probe.probed, hasLength(10));
    expect(result.liveModels, hasLength(10));
  });

  test(
    'a custom provider with manual models is probed on those models',
    () async {
      // The real discovery service answers a custom provider with a hand-written
      // model list without sending a request.
      final fake = FakeHttpClientAdapter(
        (options, body) async => throw StateError('no request was expected'),
      );
      final probe = _FakeProbe(<String, ProbeResult>{});
      final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
      final service = AllKeysProbeService(
        discovery: ModelDiscoveryService(dio: dioWith(fake)),
        probe: probe,
        keys: keys,
        modelGap: Duration.zero,
        rateLimitRetryWait: Duration.zero,
      );

      final result = await service.run(
        providers: <ProviderInfo>[
          _provider(
            'custom-ollama',
            isCustom: true,
            modelIds: const <String>['llama3.2', 'qwen2.5'],
          ),
        ],
        catalog: const [],
      );

      // Best-ranked first, so qwen is probed before llama.
      expect(probe.probed, <String>['qwen2.5', 'llama3.2']);
      expect(fake.requests, isEmpty);
      expect(result.liveModels, hasLength(2));
      expect(result.providers.single.discovery.error, isNull);
    },
  );

  test('a failed probe is reported per provider', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'llama3.2'),
          DiscoveredModel(id: 'qwen2.5'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{
      'llama3.2': const ProbeResult(
        ok: false,
        message: 'invalid key',
        latency: Duration(milliseconds: 10),
        httpStatus: 401,
        technicalDetail: 'HTTP 401',
      ),
      'qwen2.5': const ProbeResult(
        ok: false,
        message: 'invalid key',
        latency: Duration(milliseconds: 10),
        httpStatus: 401,
        technicalDetail: 'HTTP 401',
      ),
    });
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    final provider = result.providers.single;
    final failed = provider.models.where((model) => !model.result.ok).toList();
    expect(failed, hasLength(2));
    expect(
      failed.map((model) => model.modelId),
      containsAll(<String>['llama3.2', 'qwen2.5']),
    );
    expect(failed.first.result.technicalDetail, contains('401'));
    expect(provider.discovery.error, isNull);
  });

  test('a truncated provider reports the available model count', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': DiscoveryResult(
        models: List<DiscoveredModel>.generate(
          12,
          (index) => DiscoveredModel(id: 'model-$index'),
        ),
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    final provider = result.providers.single;
    expect(provider.availableModelCount, 12);
    expect(provider.truncated, isTrue);
    expect(provider.selectedModelCount, 10);
    expect(provider.models, hasLength(10));
  });

  test('a catalogue provider is not capped', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': DiscoveryResult(
        models: List<DiscoveredModel>.generate(
          12,
          (index) => DiscoveredModel(id: 'model-$index'),
        ),
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'a': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(probe.probed, hasLength(12));
    expect(result.providers.single.truncated, isFalse);
    expect(result.providers.single.availableModelCount, 12);
  });

  test('duplicate model IDs are probed once', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'llama3.2'),
          DiscoveredModel(id: 'llama3.2'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    expect(probe.probed, <String>['llama3.2']);
  });

  test('a model ID with surrounding whitespace is normalized', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: ' llama3.2 ')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    expect(probe.probed, <String>['llama3.2']);
    expect(result.providers.single.models.single.modelId, 'llama3.2');
  });

  test('the first of two identical model IDs wins', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'llama3.2', displayName: 'first'),
          DiscoveredModel(id: 'llama3.2', displayName: 'second'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
      catalog: const [],
    );

    // The duplicate is dropped, so the model is probed and reported once.
    expect(probe.probed, <String>['llama3.2']);
    expect(result.providers.single.models, hasLength(1));
    expect(result.providers.single.models.single.modelId, 'llama3.2');
  });

  test('the first of two identical model IDs is the one that is kept', () {
    final unique = uniqueDiscoveredModels(<DiscoveredModel>[
      const DiscoveredModel(id: 'llama3.2', displayName: 'first'),
      const DiscoveredModel(id: 'llama3.2', displayName: 'second'),
    ]);

    expect(unique, hasLength(1));
    expect(unique.single.displayName, 'first');
  });

  test('a model ID with surrounding whitespace is normalized', () {
    final unique = uniqueDiscoveredModels(<DiscoveredModel>[
      const DiscoveredModel(id: ' llama3.2 ', displayName: 'padded'),
    ]);

    expect(unique.single.id, 'llama3.2');
    expect(unique.single.displayName, 'padded');
  });

  test('probes every discovered model and sorts live models by rank', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'claude-3'),
          DiscoveredModel(id: 'llama-3'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'a': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(probe.probed, ['claude-3', 'llama-3']);
    expect(result.liveModels.map((model) => model.modelId), [
      'claude-3',
      'llama-3',
    ]);
  });

  test('stops a provider on 429', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'm1'),
          DiscoveredModel(id: 'm2'),
          DiscoveredModel(id: 'm3'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{
      'm1': const ProbeResult(
        ok: true,
        message: 'ok',
        latency: Duration(milliseconds: 10),
      ),
      'm2': const ProbeResult(
        ok: false,
        message: 'rate',
        latency: Duration(milliseconds: 10),
        httpStatus: 429,
      ),
    });
    final keys = _FakeKeys(<String, String>{'a': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(probe.probed, ['m1', 'm2', 'm2', 'm2', 'm2']); // 3 adaptive retries
    expect(result.providers.single.stoppedEarly, isTrue);
    expect(result.providers.single.stopReason, ProbeStopReason.rateLimit);
  });

  test(
    'a rate limit keeps the selected count apart from the probed count',
    () async {
      final discovery = _FakeDiscovery(<String, DiscoveryResult>{
        'custom-ollama': DiscoveryResult(
          models: List<DiscoveredModel>.generate(
            12,
            (index) => DiscoveredModel(id: 'model-$index'),
          ),
        ),
      });
      final probe = _FakeProbe(<String, ProbeResult>{
        'model-2': const ProbeResult(
          ok: false,
          message: 'rate',
          latency: Duration(milliseconds: 10),
          httpStatus: 429,
        ),
      });
      final keys = _FakeKeys(<String, String>{'custom-ollama': 'sk-test'});
      final service = AllKeysProbeService(
        discovery: discovery,
        probe: probe,
        keys: keys,
        modelGap: Duration.zero,
        rateLimitRetryWait: Duration.zero,
      );

      final result = await service.run(
        providers: <ProviderInfo>[_provider('custom-ollama', isCustom: true)],
        catalog: const [],
      );

      final provider = result.providers.single;
      // The cap selected ten models, the rate limit stopped the run after three.
      expect(provider.selectedModelCount, 10);
      expect(provider.availableModelCount, 12);
      expect(provider.truncated, isTrue);
      expect(provider.models, hasLength(3));
      expect(provider.stoppedEarly, isTrue);
    },
  );

  test('skips providers without a saved key', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(result.providers, isEmpty);
    expect(probe.probed, isEmpty);
  });

  test('providers that need no key are still tested', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'llama3.2')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a', requiresKey: false)],
      catalog: const [],
    );

    expect(result.providers, hasLength(1));
    expect(probe.probed, <String>['llama3.2']);
  });

  test('onlyProviderSlug probes only the selected provider', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'a-one'),
          DiscoveredModel(id: 'a-two'),
        ],
      ),
      'b': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'b-one')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{
      'a-two': const ProbeResult(
        ok: false,
        message: 'no',
        latency: Duration(milliseconds: 5),
      ),
    });
    final keys = _FakeKeys(<String, String>{'a': 'sk-a', 'b': 'sk-b'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final streamed = <LiveModelResult>[];
    final result = await service.run(
      providers: <ProviderInfo>[_provider('a'), _provider('b')],
      catalog: const [],
      onlyProviderSlug: 'a',
      onModelResult: streamed.add,
    );

    // Provider b is neither discovered nor probed.
    expect(probe.probed, <String>['a-one', 'a-two']);
    expect(result.providers, hasLength(1));
    expect(result.providers.single.provider.slug, 'a');

    // Results stream progressively and the summary counts match.
    expect(streamed.map((model) => model.modelId), <String>['a-one', 'a-two']);
    expect(streamed.where((model) => model.result.ok), hasLength(1));
    expect(result.liveModels, hasLength(1));
  });

  test('onlyProviderSlug without a saved key probes nothing', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'a-one')],
      ),
      'b': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'b-one')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'b': 'sk-b'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a'), _provider('b')],
      catalog: const [],
      onlyProviderSlug: 'a',
    );

    expect(result.providers, isEmpty);
    expect(probe.probed, isEmpty);
  });
  test('providers run in parallel up to the concurrency cap', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      for (var i = 0; i < 8; i++)
        'p$i': const DiscoveryResult(
          models: <DiscoveredModel>[DiscoveredModel(id: 'llama3.2')],
        ),
    });
    var inFlight = 0;
    var maxInFlight = 0;
    final probe = _SlowProbe(() async {
      inFlight++;
      if (inFlight > maxInFlight) maxInFlight = inFlight;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      inFlight--;
    });
    final keys = _FakeKeys(<String, String>{
      for (var i = 0; i < 8; i++) 'p$i': 'sk-test',
    });
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      providerConcurrency: 3,
    );

    final result = await service.run(
      providers: <ProviderInfo>[for (var i = 0; i < 8; i++) _provider('p$i')],
      catalog: const [],
    );

    expect(maxInFlight, 3);
    expect(result.providers, hasLength(8));
    // Provider order in the report follows the input, not completion.
    expect(result.providers.map((r) => r.provider.slug), <String>[
      for (var i = 0; i < 8; i++) 'p$i',
    ]);
  });

  test('an unreachable provider stops after three timeouts', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': DiscoveryResult(
        models: List<DiscoveredModel>.generate(
          10,
          (index) => DiscoveredModel(id: 'model-$index'),
        ),
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{
      for (var i = 0; i < 10; i++)
        'model-$i': const ProbeResult(
          ok: false,
          message: StringsFa.probeTimeout,
          latency: Duration(seconds: 12),
          errorKind: ProbeErrorKind.timeout,
        ),
    });
    final keys = _FakeKeys(<String, String>{'a': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final result = await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(probe.probed, hasLength(3));
    expect(result.providers.single.stoppedEarly, isTrue);
    expect(result.providers.single.stopReason, ProbeStopReason.unreachable);
  });

  test('models are probed best-ranked first', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'phi-3'),
          DiscoveredModel(id: 'claude-sonnet'),
          DiscoveredModel(id: 'llama-3'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'a': 'sk-test'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    await service.run(
      providers: <ProviderInfo>[_provider('a')],
      catalog: const [],
    );

    expect(probe.probed, <String>['claude-sonnet', 'llama-3', 'phi-3']);
  });

  test('partial results stream as each provider finishes', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'a': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'llama3.2')],
      ),
      'b': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'llama3.2')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final keys = _FakeKeys(<String, String>{'a': 'sk', 'b': 'sk'});
    final service = AllKeysProbeService(
      discovery: discovery,
      probe: probe,
      keys: keys,
      modelGap: Duration.zero,
      rateLimitRetryWait: Duration.zero,
    );

    final partials = <int>[];
    await service.run(
      providers: <ProviderInfo>[_provider('a'), _provider('b')],
      catalog: const [],
      onPartialResult: (partial) => partials.add(partial.providers.length),
    );

    expect(partials, <int>[1, 2]);
  });
}
