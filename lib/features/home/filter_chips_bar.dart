import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/features/home/model_filter.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

/// The quick filters of the home list, on the list itself.
///
/// The three filters behind a sheet are the ones the user reaches for most
/// often, so hiding them behind a tap costs a tap every time. The chips sit in
/// one scrollable row above the catalogue: one row on a phone, one row on a
/// tablet, and no row at all when nothing is active.
class FilterChipsBar extends ConsumerWidget {
  const FilterChipsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterProvider);
    if (filter.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
        children: [
          if (filter.noCreditCardOnly)
            _QuickFilterChip(
              label: StringsFa.noCreditCardShort,
              onTap: () => _set(
                ref,
                filter.copyWith(noCreditCardOnly: false),
              ),
            ),
          if (filter.verifiedOnly)
            _QuickFilterChip(
              label: StringsFa.verified,
              onTap: () => _set(ref, filter.copyWith(verifiedOnly: false)),
            ),
          if (filter.favoritesOnly)
            _QuickFilterChip(
              label: StringsFa.favoritesOnly,
              onTap: () => _set(ref, filter.copyWith(favoritesOnly: false)),
            ),
          if (filter.modalities.isNotEmpty)
            _QuickFilterChip(
              label: StringsFa.modalityLabel(filter.modalities.first),
              onTap: () => _set(ref, filter.copyWith(modalities: const {})),
            ),
          if (filter.sort != ModelSort.score)
            _QuickFilterChip(
              label: sortLabel(filter.sort),
              onTap: () => _set(ref, filter.copyWith(sort: ModelSort.score)),
            ),
          _QuickFilterChip(
            label: StringsFa.clearFilters,
            icon: Icons.filter_alt_off,
            onTap: () => ref.read(filterProvider.notifier).clear(),
          ),
        ],
      ),
    );
  }

  void _set(WidgetRef ref, ModelFilter filter) {
    ref.read(filterProvider.notifier).update(filter);
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InputChip(
        label: Text(label),
        // The chip says which filter is active and removes it when tapped, so
        // its icon is a remove icon rather than the sheet's close icon: two
        // identical icons on one screen are indistinguishable in a test and
        // to a screen reader.
        avatar: Icon(
          icon ?? Icons.remove_circle_outline,
          size: 16,
        ),
        onPressed: onTap,
      ),
    );
  }
}

/// The Persian label of a sort order, shared with the filter sheet.
String sortLabel(ModelSort sort) {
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
