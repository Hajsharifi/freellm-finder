import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/catalog_repository.dart';
import 'package:freellm_finder/features/home/filter_sheet.dart';
import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/features/home/model_tile.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/utils/formatters.dart';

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
    ref.read(filterProvider.notifier).update(
          (filter) => filter.copyWith(query: value),
        );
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
    final newIds = ref.watch(newModelIdsProvider).valueOrNull ?? const <String>{};
    final update = ref.watch(updateInfoProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFa.appName),
        actions: [
          IconButton(
            tooltip: StringsFa.history,
            onPressed: () => context.push('/history'),
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: StringsFa.apiKeys,
            onPressed: () => context.push('/keys'),
            icon: const Icon(Icons.vpn_key_outlined),
          ),
          IconButton(
            tooltip: StringsFa.providers,
            onPressed: () => context.push('/providers'),
            icon: const Icon(Icons.dns_outlined),
          ),
          IconButton(
            tooltip: StringsFa.liveModels,
            onPressed: () => context.push('/live'),
            icon: const Icon(Icons.bolt),
          ),
          IconButton(
            tooltip: StringsFa.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorState(onRetry: _refresh),
        data: (snapshot) => Column(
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
            if (snapshot.isStale) _StaleBanner(snapshot: snapshot),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: models.isEmpty
                    ? _EmptyState(hasFilters: filter.isActive)
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                        itemCount: models.length,
                        itemBuilder: (context, index) =>
                            ModelTile(model: models[index]),
                      ),
              ),
            ),
          ],
        ),
      ),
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
        borderRadius: BorderRadius.circular(12),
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
        borderRadius: BorderRadius.circular(12),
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

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.snapshot});

  final CatalogSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reason = snapshot.staleReason;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.cloud_off,
            size: 20,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  StringsFa.staleData,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    reason,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  '${StringsFa.lastUpdated}: '
                  '${formatDateTime(snapshot.sourceUpdatedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
              ],
            ),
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 96, 32, 32),
          child: Column(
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
      ],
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
