import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/decks_providers.dart';
import '../domain/deck_summary.dart';
import 'widgets/deck_card.dart';
import 'widgets/delete_deck_dialog.dart';

/// Main **My Decks** screen displaying live search across name and description,
/// real SQLite card/due metrics, and create/edit/delete entry points.
class DecksScreen extends ConsumerStatefulWidget {
  const DecksScreen({super.key});

  @override
  ConsumerState<DecksScreen> createState() => _DecksScreenState();
}

class _DecksScreenState extends ConsumerState<DecksScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(deckSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(deckSearchQueryProvider.notifier).clear();
  }

  Future<void> _confirmAndDelete(DeckSummary summary) async {
    final confirmed = await showDeleteDeckDialog(
      context,
      deck: summary.deck,
      cardCount: summary.totalCards,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(deckActionsProvider).deleteDeck(summary.deck.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${summary.deck.name}".')),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete deck. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final allDecksAsync = ref.watch(decksWithStatsStreamProvider);
    final filteredAsync = ref.watch(filteredDecksProvider);
    final query = ref.watch(deckSearchQueryProvider);
    final totalCount = allDecksAsync.value?.length ?? 0;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('My Decks'),
            if (allDecksAsync.hasValue) ...[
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
            tooltip: 'Create Deck',
            onPressed: () => context.push(AppRoutes.deckCreate),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.deckCreate),
        backgroundColor: isDark
            ? AppColors.teal
            : AppColors.tealAccessibleLight,
        foregroundColor: isDark ? AppColors.navy : Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Deck'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Live search input (matches name and description)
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
                  ref.read(deckSearchQueryProvider.notifier).setQuery(value);
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search decks by name or description...',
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

            // Deck list / state views
            Expanded(
              child: filteredAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                error: (_, _) => EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'Unable to load decks',
                  message:
                      'Something went wrong while reading your local library.',
                  actionLabel: 'Retry',
                  accentColor: theme.colorScheme.error,
                  onAction: () => ref.invalidate(decksWithStatsStreamProvider),
                ),
                data: (items) {
                  if (totalCount == 0) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(decksWithStatsStreamProvider);
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: AppSpacing.xl),
                          EmptyStateView(
                            icon: Icons.style_outlined,
                            title: 'No decks yet',
                            message:
                                'Create your first deck to organize subjects '
                                'and prepare for focused study sessions.',
                            actionLabel: 'Create Deck',
                            accentColor: isDark
                                ? AppColors.teal
                                : AppColors.tealAccessibleLight,
                            onAction: () => context.push(AppRoutes.deckCreate),
                          ),
                        ],
                      ),
                    );
                  }

                  if (items.isEmpty && query.trim().isNotEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: AppSpacing.xl),
                        EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching decks',
                          message:
                              'No decks match "${query.trim()}". Try a '
                              'different search term.',
                          actionLabel: 'Clear Search',
                          accentColor: isDark
                              ? AppColors.amber
                              : AppColors.amberAccessibleLight,
                          onAction: _clearSearch,
                        ),
                      ],
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(decksWithStatsStreamProvider);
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
                        final summary = items[index];
                        return DeckCard(
                          summary: summary,
                          onTap: () => context.push(
                            AppRoutes.deckDetailsPath(summary.deck.id),
                          ),
                          onEdit: () => context.push(
                            AppRoutes.deckEditPath(summary.deck.id),
                          ),
                          onDelete: () => _confirmAndDelete(summary),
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
