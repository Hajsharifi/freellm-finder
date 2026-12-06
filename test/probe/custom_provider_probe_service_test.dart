import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/model_discovery_service.dart';
import 'package:freellm_finder/discovery/model_probe.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/probe/custom_provider_probe_service.dart';
import 'package:freellm_finder/probe/probe_adapter.dart';
import 'package:freellm_finder/probe/probe_auth.dart';

import '../support/sqlite_test_config.dart';

class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

class _FakeDiscovery implements ModelDiscoveryService {
  _FakeDiscovery(this.results);

  final Map<String, DiscoveryResult> results;

  int calls = 0;

  @override
  Future<DiscoveryResult> discover(
    ProviderInfo provider,
    ProbeAuth auth,
  ) async {
    calls++;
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

ProviderInfo _provider({
  List<String> modelIds = const <String>[],
  bool requiresKey = true,
}) {
  return ProviderInfo(
    slug: 'custom-ollama',
    name: 'Ollama',
    baseUrl: 'http://192.168.1.10:11434/v1',
    status: 'Custom',
    freeModelsCount: modelIds.length,
    verifiedProtocols: const <String>[],
    isCustom: true,
    apiFormat: 'OpenAI Chat Completions',
    modelIds: modelIds,
    requiresKey: requiresKey,
  );
}

void main() {
  setUpAll(configureSqliteForTests);

  late AppDatabase db;
  late KeyStore keys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    keys = KeyStore(storage: _MemoryStorage());
  });

  tearDown(() async {
    await db.close();
  });

  test('manual model IDs are probed without discovery', () async {
    await keys.save('custom-ollama', 'sk-test');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(
      provider: _provider(modelIds: const <String>['llama3.2', 'qwen2.5']),
    );

    expect(discovery.calls, 0);
    expect(probe.probed, <String>['llama3.2', 'qwen2.5']);
    expect(summary.outcomes, hasLength(2));
    expect(summary.succeeded, 2);
    expect(summary.outcomes.first.model.displayName, 'llama3.2');
  });

  test('a duplicate model ID is probed once', () async {
    await keys.save('custom-ollama', 'sk-test');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    // A legacy row or an imported backup can still hold a duplicate.
    final summary = await service.run(
      provider: _provider(
        modelIds: const <String>['llama3.2', 'llama3.2', ' qwen2.5 '],
      ),
    );

    expect(probe.probed, <String>['llama3.2', 'qwen2.5']);
    expect(summary.outcomes, hasLength(2));
  });

  test('a missing key is not an error when the provider needs no key',
      () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[DiscoveredModel(id: 'llama3.2')],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(
      provider: _provider(requiresKey: false),
    );

    expect(discovery.calls, 1);
    expect(probe.probed, <String>['llama3.2']);
    expect(summary.succeeded, 1);
  });

  test('a provider that needs a key reports the missing key', () async {
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(provider: _provider());

    expect(summary.error, isNotNull);
    expect(summary.outcomes, isEmpty);
    expect(discovery.calls, 0);
    expect(probe.probed, isEmpty);
  });

  test('the batch stops on a 429', () async {
    await keys.save('custom-ollama', 'sk-test');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{
      'custom-ollama': const DiscoveryResult(
        models: <DiscoveredModel>[
          DiscoveredModel(id: 'm1'),
          DiscoveredModel(id: 'm2'),
          DiscoveredModel(id: 'm3'),
        ],
      ),
    });
    final probe = _FakeProbe(<String, ProbeResult>{
      'm1': const ProbeResult(
        ok: false,
        message: 'rate',
        latency: Duration(milliseconds: 10),
        httpStatus: 429,
      ),
    });
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(provider: _provider());

    expect(probe.probed, <String>['m1']);
    expect(summary.stoppedEarly, isTrue);
  });

  test('at most ten models are probed', () async {
    await keys.save('custom-ollama', 'sk-test');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(
      provider: _provider(
        modelIds: List<String>.generate(12, (index) => 'model-$index'),
      ),
    );

    expect(probe.probed, hasLength(10));
    expect(summary.outcomes, hasLength(10));
  });

  test('the API key never reaches the summary or the recorded row', () async {
    await keys.save('custom-ollama', 'sk-secret-123');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{
      'llama3.2': const ProbeResult(
        ok: false,
        message: 'the key sk-secret-123 was rejected',
        latency: Duration(milliseconds: 10),
        httpStatus: 401,
        technicalDetail: 'sent sk-secret-123',
      ),
    });
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(
      provider: _provider(modelIds: const <String>['llama3.2']),
    );

    expect(summary.outcomes.single.result.message,
        isNot(contains('sk-secret-123')));
    expect(
      summary.outcomes.single.result.technicalDetail,
      isNot(contains('sk-secret-123')),
    );

    final rows = await db.select(db.probes).get();
    expect(rows, hasLength(1));
    expect(rows.single.message, isNot(contains('sk-secret-123')));
    expect(rows.single.technicalDetail, isNot(contains('sk-secret-123')));
  });

  test('an opaque credential that the provider echoed is not recorded',
      () async {
    // The provider can put a credential of its own into the answer — a key of
    // another account, or a token of an earlier session. The app does not
    // know that token, but it must not keep it either.
    const echoed = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9tU1vW3xY5z';
    await keys.save('custom-ollama', 'sk-secret-123');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{
      'llama3.2': const ProbeResult(
        ok: false,
        message: 'request failed',
        latency: Duration(milliseconds: 10),
        httpStatus: 401,
        technicalDetail: 'token aB3dE5fG7hI9jK1lM3nO5pQ7rS9tU1vW3xY5z rejected',
      ),
    });
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    final summary = await service.run(
      provider: _provider(modelIds: const <String>['llama3.2']),
    );

    expect(
      summary.outcomes.single.result.technicalDetail ?? '',
      isNot(contains(echoed)),
    );
    expect(summary.outcomes.single.result.technicalDetail, contains('***'));

    final rows = await db.select(db.probes).get();
    expect(rows.single.technicalDetail ?? '', isNot(contains(echoed)));
    expect(rows.single.technicalDetail, contains('***'));
  });

  test('the probe result is recorded in the history', () async {
    await keys.save('custom-ollama', 'sk-test');
    final discovery = _FakeDiscovery(<String, DiscoveryResult>{});
    final probe = _FakeProbe(<String, ProbeResult>{});
    final service = CustomProviderProbeService(
      db: db,
      keys: keys,
      discovery: discovery,
      probe: probe,
    );

    await service.run(
      provider: _provider(modelIds: const <String>['llama3.2']),
    );

    final rows = await db.select(db.probes).get();
    expect(rows, hasLength(1));
    expect(rows.single.rowId, 'custom:custom-ollama:llama3.2');
    expect(rows.single.ok, isTrue);
  });
}
