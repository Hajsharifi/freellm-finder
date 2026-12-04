import 'package:freellm_finder/data/models/free_model.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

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
