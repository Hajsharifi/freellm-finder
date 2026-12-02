import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// Modal sheet with provider, credit-card, verification and modality filters.
class FilterSheet extends ConsumerWidget {
  const FilterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterProvider);
    final snapshot = ref.watch(catalogProvider).valueOrNull;
    final providers = _providers(snapshot);
    final theme = Theme.of(context);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 8),
              child: Row(
                children: [
                  Text(StringsFa.filters, style: theme.textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    tooltip: StringsFa.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  const _SectionTitle(StringsFa.provider),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final provider in providers)
                        FilterChip(
                          label: Text(provider.name),
                          selected: filter.providerSlugs.contains(
                            provider.slug,
                          ),
                          onSelected: (_) => _toggleProvider(
                            ref,
                            filter,
                            provider.slug,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(StringsFa.noCreditCard),
                    value: filter.noCreditCardOnly,
                    onChanged: (value) => _update(
                      ref,
                      filter.copyWith(noCreditCardOnly: value),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(StringsFa.verifiedOnly),
                    value: filter.verifiedOnly,
                    onChanged: (value) => _update(
                      ref,
                      filter.copyWith(verifiedOnly: value),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(StringsFa.favoritesOnly),
                    value: filter.favoritesOnly,
                    onChanged: (value) => _update(
                      ref,
                      filter.copyWith(favoritesOnly: value),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const _SectionTitle(StringsFa.modality),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final modality in StringsFa.modalityOrder)
                        FilterChip(
                          label: Text(StringsFa.modalityLabel(modality)),
                          selected: filter.modalities.contains(modality),
                          onSelected: (_) => _toggleModality(
                            ref,
                            filter,
                            modality,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle(StringsFa.sortBy),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final sort in ModelSort.values)
                        ChoiceChip(
                          label: Text(_sortLabel(sort)),
                          selected: filter.sort == sort,
                          onSelected: (_) =>
                              _update(ref, filter.copyWith(sort: sort)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: filter.isActive
                          ? () => _update(ref, const ModelFilter())
                          : null,
                      icon: const Icon(Icons.filter_alt_off),
                      label: const Text(StringsFa.clearFilters),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(StringsFa.apply),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<ProviderInfo> _providers(CatalogSnapshot? snapshot) {
    if (snapshot == null) return const <ProviderInfo>[];
    if (snapshot.providers.isNotEmpty) return snapshot.providers;

    final seen = <String>{};
    final derived = <ProviderInfo>[];
    for (final model in snapshot.models) {
      if (!seen.add(model.providerSlug)) continue;
      derived.add(
        ProviderInfo(
          slug: model.providerSlug,
          name: model.providerName,
          status: 'unknown',
          freeModelsCount: 0,
          verifiedProtocols: const <String>[],
        ),
      );
    }
    derived.sort((a, b) => a.name.compareTo(b.name));
    return derived;
  }

  static void _update(WidgetRef ref, ModelFilter filter) {
    ref.read(filterProvider.notifier).state = filter;
  }

  static void _toggleProvider(
    WidgetRef ref,
    ModelFilter filter,
    String slug,
  ) {
    final next = Set<String>.from(filter.providerSlugs);
    if (!next.add(slug)) next.remove(slug);
    _update(ref, filter.copyWith(providerSlugs: next));
  }

  static void _toggleModality(
    WidgetRef ref,
    ModelFilter filter,
    String modality,
  ) {
    final next = Set<String>.from(filter.modalities);
    if (!next.add(modality)) next.remove(modality);
    _update(ref, filter.copyWith(modalities: next));
  }

  static String _sortLabel(ModelSort sort) {
    switch (sort) {
      case ModelSort.score:
        return StringsFa.sortScore;
      case ModelSort.context:
        return StringsFa.sortContext;
      case ModelSort.released:
        return StringsFa.sortReleased;
      case ModelSort.rateLimit:
        return StringsFa.sortRateLimit;
      case ModelSort.name:
        return StringsFa.sortName;
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
