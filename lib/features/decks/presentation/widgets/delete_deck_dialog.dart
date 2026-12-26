import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../domain/deck.dart';

/// Displays a confirmation dialog explaining SQLite cascade deletion before
/// removing a deck.
///
/// Returns `true` if the user confirmed deletion, or `false` otherwise.
Future<bool> showDeleteDeckDialog(
  BuildContext context, {
  required Deck deck,
  required int cardCount,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _DeleteDeckDialog(deck: deck, cardCount: cardCount),
  );
  return result ?? false;
}

class _DeleteDeckDialog extends StatelessWidget {
  const _DeleteDeckDialog({
    required this.deck,
    required this.cardCount,
  });

  final Deck deck;
  final int cardCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final cardPhrase = cardCount == 1
        ? '1 flashcard and its review history'
        : cardCount > 1
        ? '$cardCount flashcards and their review history'
        : 'any flashcards and associated review history in this deck';

    return AlertDialog(
      icon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: theme.colorScheme.error.withValues(alpha: 0.14),
          borderRadius: AppRadii.lgBorder,
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.error,
          size: 26,
        ),
      ),
      title: const Text('Delete deck?'),
      content: Text(
        'Are you sure you want to delete "${deck.name}"?\n\n'
        'This action cannot be undone and will permanently remove $cardPhrase '
        'from this device.',
        style: theme.textTheme.bodyMedium?.copyWith(color: brand.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
            minimumSize: const Size(0, 44),
          ),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
