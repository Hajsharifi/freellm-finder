import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// The most models probed in one run for a custom provider.
///
/// A user-defined provider can expose hundreds of models; the batch is capped
/// so one provider cannot hammer its endpoint.
const int customProviderMaxModels = 10;

/// Trims the model IDs, drops the empty ones and removes the duplicates.
///
/// A duplicate model ID would be probed twice and would break the live-model
/// table, whose primary key is the provider slug plus the model ID. Every
/// path that turns a model list into a list of probes goes through here, so a
/// legacy row or an imported backup cannot smuggle a duplicate in.
List<String> normalizeCustomModelIds(List<String> modelIds) {
  final seen = <String>{};
  final unique = <String>[];
  for (final id in modelIds) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) continue;
    if (!seen.add(trimmed)) continue;
    unique.add(trimmed);
  }
  return unique;
}

/// The slug and model ID of a custom provider's probe-history row.
///
/// Returns null when [rowId] is not a custom-provider row ID.
({String slug, String modelId})? parseCustomProbeRowId(String rowId) {
  if (!rowId.startsWith('custom:')) return null;
  final rest = rowId.substring('custom:'.length);
  final separator = rest.indexOf(':');
  if (separator <= 0 || separator == rest.length - 1) return null;
  return (
    slug: rest.substring(0, separator),
    modelId: rest.substring(separator + 1)
  );
}

/// The probe-history row ID for a custom provider's model.
String customProviderProbeRowId(String providerSlug, String modelId) =>
    'custom:$providerSlug:$modelId';

/// Builds the catalog-shaped row for a custom provider's model.
///
/// Custom providers have no detail page on freellm.net, so the row ID is
/// derived from the provider slug and the model ID.
FreeModel customProviderModel(ProviderInfo provider, String modelId) =>
    FreeModel(
      rowId: customProviderProbeRowId(provider.slug, modelId),
      providerSlug: provider.slug,
      providerName: provider.name,
      displayName: modelId,
      detailPath: '',
      modalities: const <String>{'text'},
      noCreditCard: true,
      verified: false,
      free: true,
      statusText: StringsFa.customProviderStatus,
    );
