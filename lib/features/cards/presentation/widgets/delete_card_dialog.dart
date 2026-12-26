import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../domain/study_card.dart';

/// Displays a confirmation dialog before deleting a flashcard and its
/// associated review history.
///
/// Returns `true` if the user confirmed deletion, or `false` otherwise.
Future<bool> showDeleteCardDialog(
  BuildContext context, {
  required StudyCard card,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _DeleteCardDialog(card: card),
  );
  return result ?? false;
}

class _DeleteCardDialog extends StatelessWidget {
  const _DeleteCardDialog({required this.card});

  final StudyCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final preview = card.question.length > 80
        ? '${card.question.substring(0, 77)}...'
        : card.question;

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
      title: const Text('Delete flashcard?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.55,
              ),
              borderRadius: AppRadii.mdBorder,
              border: Border.all(color: brand.subtleBorder),
            ),
            child: Text(
              preview,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'This action cannot be undone and will permanently remove this '
            'flashcard along with its review history.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: brand.textSecondary,
            ),
          ),
        ],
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
