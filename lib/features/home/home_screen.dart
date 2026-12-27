import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/features/home/catalog_diff_section.dart';
import 'package:freellm_finder/features/home/filter_chips_bar.dart';
import 'package:freellm_finder/features/home/first_run_guide.dart';
import 'package:freellm_finder/features/home/filter_sheet.dart';
import 'package:freellm_finder/features/home/best_model_card.dart';
import 'package:freellm_finder/features/home/home_dashboard.dart';
import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/features/home/model_tile.dart';
import 'package:freellm_finder/features/home/model_tile_skeleton.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// Home screen: searchable, filterable list of free models.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(catalogRepositoryProvider).refresh();
    } catch (_) {
      // The repository already falls back to cached/asset data; keep the UI
      // usable even if the refresh fails unexpectedly.
    }
    // The dashboard reads the numbers once, so a refresh has to tell it that
    // they moved: the key count, the last test, the live count and the
    // catalogue diff are all new after a refresh.
    ref.invalidate(savedKeyCountProvider);
    ref.invalidate(lastProbeProvider);
    ref.invalidate(liveModelCountProvider);
    ref.invalidate(catalogDiffProvider);
  }

  Future<void> _openRelease(String url) async {
    final launcher = ref.read(externalUrlLauncherProvider);
    final opened = await launcher(Uri.parse(url));
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsFa.openLinkError)),
      );
    }
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FilterSheet(),
    );
  }

  void _setQuery(String value) {
    final current = ref.read(filterProvider);
    ref.read(filterProvider.notifier).update(current.copyWith(query: value));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ModelFilter>(filterProvider, (previous, next) {
      if (next.query != _searchController.text) {
        _searchController.value = TextEditingValue(
          text: next.query,
          selection: TextSelection.collapsed(offset: next.query.length),
        );
      }
    });

    final snapshotAsync = ref.watch(catalogProvider);
    final filter = ref.watch(filterProvider);
    final models = ref.watch(filteredModelsProvider);
    final newIds =
        ref.watch(newModelIdsProvider).valueOrNull ?? const <String>{};
    final update = ref.watch(updateInfoProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFa.appName),
        actions: [
          IconButton(
            tooltip: StringsFa.filter,
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: filter.isActive,
              child: const Icon(Icons.tune),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: snapshotAsync.when(
        // A catalogue being read is a list of placeholders: the user sees how
        // many rows the screen can hold, not a spinner that says nothing.
        loading: () => const _SkeletonList(),
        error: (error, stackTrace) => _ErrorState(onRetry: _refresh),
        data: (_) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: _setQuery,
                decoration: InputDecoration(
                  hintText: StringsFa.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: filter.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: StringsFa.clearSearch,
                          onPressed: () {
                            _searchController.clear();
                            _setQuery('');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
            ),
            if (update != null && update.isNewer)
              _UpdateBanner(
                version: update.latestVersion,
                onOpen: () => _openRelease(update.releaseUrl),
              ),
            if (newIds.isNotEmpty)
              _NewModelsBanner(
                count: newIds.length,
                onMarkSeen: () async {
                  await ref.read(catalogRepositoryProvider).markNewModelsSeen();
                  ref.invalidate(newModelIdsProvider);
                },
              ),
            // The quick filters sit between the search field and the list, so
            // an active filter is visible while the list it changed is read.
            const FilterChipsBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                // The dashboard is the head of the list, not a fixed block: it
                // is the first thing on the screen, and it scrolls away as
                // soon as the user starts reading models.
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: HomeDashboard(),
                      ),
                    ),
                    // The change report follows the dashboard: it answers the
                    // next question the dashboard raises, "and what moved?".
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: BestModelCard(),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: ModelDeathNotices(),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: CatalogDiffSection(),
                      ),
                    ),
                    // The first-run guide sits above the catalogue: it is the
                    // only thing on the screen before a key is saved, and it
                    // disappears the moment one is.
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: FirstRunGuide(),
                      ),
                    ),
                    if (models.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(hasFilters: filter.isActive),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverList.builder(
                          itemCount: models.length,
                          itemBuilder: (context, index) =>
                              ModelTile(model: models[index]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: ModelTileSkeleton.visibleCount,
      itemBuilder: (context, index) => const ModelTileSkeleton(),
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({required this.version, required this.onOpen});

  final String version;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.system_update,
            size: 20,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              StringsFa.updateAvailable(version),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onOpen,
            child: const Text(StringsFa.download),
          ),
        ],
      ),
    );
  }
}

class _NewModelsBanner extends StatelessWidget {
  const _NewModelsBanner({required this.count, required this.onMarkSeen});

  final int count;
  final Future<void> Function() onMarkSeen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.fiber_new,
            size: 20,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              StringsFa.newModelsBanner(count),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onMarkSeen,
            child: const Text(StringsFa.markSeen),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasFilters});

  final bool hasFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasFilters ? Icons.search_off : Icons.inbox_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              hasFilters ? StringsFa.noResults : StringsFa.noModels,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters ? StringsFa.noResultsHint : StringsFa.noModelsHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              StringsFa.loadError,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(StringsFa.retry),
            ),
          ],
        ),
      ),
    );
  }
}
