import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/capability_probe.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// Runs the capability matrix of a model and stores the results.
///
/// [CapabilityService] is the production implementation. Widget tests replace
/// it with a fake, so no request leaves the device.
abstract class CapabilityRunner {
  Future<List<CapabilityResult>> run({
    required String rowId,
    required ProviderInfo? provider,
    required String providerSlug,
    required String baseUrl,
    required String modelId,
    required String apiFormat,
  });
}

/// Tests the capabilities of a model and records the outcome.
class CapabilityService implements CapabilityRunner {
  CapabilityService({
    required CapabilityProbe probe,
    required AppDatabase db,
    required KeyStore keys,
  })  : _probe = probe,
        _db = db,
        _keys = keys;

  final CapabilityProbe _probe;
  final AppDatabase _db;
  final KeyStore _keys;

  @override
  Future<List<CapabilityResult>> run({
    required String rowId,
    required ProviderInfo? provider,
    required String providerSlug,
    required String baseUrl,
    required String modelId,
    required String apiFormat,
  }) async {
    final apiKey = await _keys.read(providerSlug);
    final needsKey = provider?.requiresKey ?? true;

    if (needsKey && (apiKey == null || apiKey.trim().isEmpty)) {
      final results = Capability.values
          .map(
            (capability) => CapabilityResult(
              capability: capability,
              ok: false,
              detail: StringsFa.probeMissingKey,
            ),
          )
          .toList();
      await _db.replaceCapabilityResults(rowId, results);
      return results;
    }

    final auth = provider == null
        ? ProbeAuth.bearer(apiKey?.trim() ?? '')
        : ProbeAuth.forProvider(provider, apiKey);

    final protocol = resolveProtocol(
      apiFormat: apiFormat,
      providerSlug: providerSlug,
      verifiedProtocols: provider?.verifiedProtocols ?? const <String>[],
    );

    final results = await _probe.probeAll(
      baseUrl: baseUrl,
      modelId: modelId,
      auth: auth,
      protocol: protocol,
    );

    await _db.replaceCapabilityResults(rowId, results);
    return results;
  }
}
