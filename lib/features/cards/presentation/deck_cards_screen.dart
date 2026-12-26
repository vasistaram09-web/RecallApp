import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../decks/data/decks_providers.dart';
import '../data/cards_providers.dart';
import '../domain/card_filter.dart';
import '../domain/study_card.dart';
import 'widgets/delete_card_dialog.dart';
import 'widgets/flashcard_list_tile.dart';

/// Displays all flashcards belonging to a selected deck with live search,
/// learning-state filtering, pull-to-refresh, and create/edit/delete actions.
class DeckCardsScreen extends ConsumerStatefulWidget {
  const DeckCardsScreen({super.key, required this.deckId});

  final int deckId;

  @override
  ConsumerState<DeckCardsScreen> createState() => _DeckCardsScreenState();
}

class _DeckCardsScreenState extends ConsumerState<DeckCardsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(cardSearchQueryProvider(widget.deckId));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(cardSearchQueryProvider(widget.deckId).notifier).clear();
  }

  void _resetFilters() {
    _clearSearch();
    ref.read(cardStateFilterProvider(widget.deckId).notifier).reset();
  }

  Future<void> _confirmAndDelete(StudyCard card) async {
    final confirmed = await showDeleteCardDialog(context, card: card);
    if (!confirmed || !mounted) return;

    try {
      await ref.read(cardActionsProvider).deleteCard(card.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Flashcard deleted.')),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete flashcard. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final deckSummaryAsync = ref.watch(deckSummaryStreamProvider(widget.deckId));
    final allCardsAsync = ref.watch(cardsByDeckStreamProvider(widget.deckId));
    final filteredCardsAsync = ref.watch(
      filteredCardsByDeckProvider(widget.deckId),
    );
    final query = ref.watch(cardSearchQueryProvider(widget.deckId));
    final activeFilter = ref.watch(cardStateFilterProvider(widget.deckId));

    final deckSummary = deckSummaryAsync.value;
    final deckName = deckSummary?.deck.name ?? 'Flashcards';
    final totalCount = allCardsAsync.value?.length ?? 0;

    if (deckSummaryAsync.hasValue && deckSummary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flashcards')),
        body: EmptyStateView(
          icon: Icons.folder_off_outlined,
          title: 'Deck not found',
          message: 'This deck does not exist or has already been deleted.',
          actionLabel: 'Back to My Decks',
          onAction: () => context.go(AppRoutes.decks),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                deckName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (allCardsAsync.hasValue) ...[
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: brand.tealSoft,
                  borderRadius: AppRadii.pillBorder,
                ),
                child: Text(
                  '$totalCount',
                  style: theme.textTheme.labelSmall?.tabular.copyWith(
                    color: isDark
                        ? AppColors.teal
                        : AppColors.tealAccessibleLight,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Add Flashcard',
            onPressed: () =>
                context.push(AppRoutes.cardCreatePath(widget.deckId)),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.cardCreatePath(widget.deckId)),
        backgroundColor: isDark
            ? AppColors.teal
            : AppColors.tealAccessibleLight,
        foregroundColor: isDark ? AppColors.navy : Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Card'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Search input (front & back, case-insensitive)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  ref
                      .read(cardSearchQueryProvider(widget.deckId).notifier)
                      .setQuery(value);
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search front or back content...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: brand.textMuted,
                  ),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                ),
              ),
            ),

            // Learning-state filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  for (final filter in CardStateFilter.values) ...[
                    FilterChip(
                      label: Text(filter.label),
                      selected: activeFilter == filter,
                      onSelected: (_) {
                        ref
                            .read(
                              cardStateFilterProvider(widget.deckId).notifier,
                            )
                            .setFilter(filter);
                      },
                      showCheckmark: false,
                      selectedColor: brand.tealSoft,
                      side: BorderSide(
                        color: activeFilter == filter
                            ? (isDark
                                  ? AppColors.teal
                                  : AppColors.tealAccessibleLight)
                            : brand.subtleBorder,
                      ),
                      labelStyle: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: activeFilter == filter
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: activeFilter == filter
                            ? (isDark
                                  ? AppColors.teal
                                  : AppColors.tealAccessibleLight)
                            : brand.textSecondary,
                      ),
                    ),
                    if (filter != CardStateFilter.values.last)
                      const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),

            // Cards list / state views
            Expanded(
              child: filteredCardsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                error: (_, _) => EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'Unable to load flashcards',
                  message:
                      'Something went wrong while reading cards for this deck.',
                  actionLabel: 'Retry',
                  accentColor: theme.colorScheme.error,
                  onAction: () =>
                      ref.invalidate(cardsByDeckStreamProvider(widget.deckId)),
                ),
                data: (items) {
                  if (totalCount == 0) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(
                          cardsByDeckStreamProvider(widget.deckId),
                        );
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: AppSpacing.xl),
                          EmptyStateView(
                            icon: Icons.note_add_outlined,
                            title: 'No flashcards yet',
                            message:
                                'Add your first flashcard to "$deckName" to '
                                'start building this deck.',
                            actionLabel: 'Add Card',
                            accentColor: isDark
                                ? AppColors.teal
                                : AppColors.tealAccessibleLight,
                            onAction: () => context.push(
                              AppRoutes.cardCreatePath(widget.deckId),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final hasActiveQueryOrFilter =
                      query.trim().isNotEmpty ||
                      activeFilter != CardStateFilter.all;

                  if (items.isEmpty && hasActiveQueryOrFilter) {
                    final message = query.trim().isNotEmpty &&
                            activeFilter != CardStateFilter.all
                        ? 'No ${activeFilter.label.toLowerCase()} cards match '
                              '"${query.trim()}".'
                        : query.trim().isNotEmpty
                        ? 'No cards match "${query.trim()}". Try a different '
                              'search term.'
                        : 'No cards are currently in the '
                              '${activeFilter.label.toLowerCase()} state.';

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: AppSpacing.xl),
                        EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching flashcards',
                          message: message,
                          actionLabel: query.trim().isNotEmpty &&
                                  activeFilter == CardStateFilter.all
                              ? 'Clear Search'
                              : 'Reset Filters',
                          accentColor: isDark
                              ? AppColors.amber
                              : AppColors.amberAccessibleLight,
                          onAction: _resetFilters,
                        ),
                      ],
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(cardsByDeckStreamProvider(widget.deckId));
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        96,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final card = items[index];
                        return FlashcardListTile(
                          card: card,
                          onTap: () => context.push(
                            AppRoutes.cardDetailsPath(widget.deckId, card.id),
                          ),
                          onEdit: () => context.push(
                            AppRoutes.cardEditPath(widget.deckId, card.id),
                          ),
                          onDelete: () => _confirmAndDelete(card),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
