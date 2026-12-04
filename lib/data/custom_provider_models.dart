import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// The most models probed in one run for a custom provider.
///
/// A user-defined provider can expose hundreds of models; the batch is capped
/// so one provider cannot hammer its endpoint.
const int customProviderMaxModels = 10;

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
