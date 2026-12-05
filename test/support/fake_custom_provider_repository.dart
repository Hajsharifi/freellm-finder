import 'dart:async';

import 'package:freellm_finder/data/custom_provider_repository.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';

/// An in-memory [CustomProviderRepository] for widget tests.
///
/// It records every save and delete instead of touching the database.
class FakeCustomProviderRepository extends CustomProviderRepository {
  FakeCustomProviderRepository({required super.db, required super.keys});

  /// Providers passed to [save], in call order.
  final List<ProviderInfo> saved = <ProviderInfo>[];

  /// The raw slug argument passed to [save], in call order.
  ///
  /// A null entry means the repository was asked to derive the slug itself.
  final List<String?> savedSlugs = <String?>[];

  /// Slugs passed to [delete], in call order.
  final List<String> deleted = <String>[];

  /// When set, [delete] waits for this completer before it returns.
  ///
  /// Used to unmount the provider card while the delete is still running.
  Completer<void>? deleteGate;

  /// The error thrown by [delete], when it should fail.
  Object? deleteError;

  @override
  Future<ProviderInfo> save({
    required String name,
    required String baseUrl,
    required String apiFormat,
    required List<String> modelIds,
    String? authHeader,
    bool requiresKey = true,
    String? slug,
  }) async {
    final provider = ProviderInfo(
      slug: slug ?? 'custom-${name.toLowerCase()}',
      name: name,
      baseUrl: baseUrl,
      status: StringsFa.customProviderStatus,
      freeModelsCount: modelIds.length,
      verifiedProtocols: const <String>[],
      isCustom: true,
      apiFormat: apiFormat,
      modelIds: modelIds,
      authHeader: authHeader,
      requiresKey: requiresKey,
    );
    saved.add(provider);
    savedSlugs.add(slug);
    return provider;
  }

  @override
  Future<void> delete(String slug) async {
    deleted.add(slug);
    await deleteGate?.future;
    final error = deleteError;
    if (error != null) throw error;
  }
}
