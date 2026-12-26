import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';

/// Prompts the user before leaving an active study session, clarifying that
/// already-submitted reviews remain saved locally.
Future<bool> showExitStudyDialog(
  BuildContext context, {
  required int reviewedCount,
  required int remainingCount,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _ExitStudyDialog(
      reviewedCount: reviewedCount,
      remainingCount: remainingCount,
    ),
  );
  return result ?? false;
}

class _ExitStudyDialog extends StatelessWidget {
  const _ExitStudyDialog({
    required this.reviewedCount,
    required this.remainingCount,
  });

  final int reviewedCount;
  final int remainingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final savedNote = reviewedCount == 0
        ? 'No reviews have been submitted yet.'
        : reviewedCount == 1
        ? '1 review you already completed is safely saved.'
        : '$reviewedCount reviews you already completed are safely saved.';

    return AlertDialog(
      icon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: brand.amberSoft,
          borderRadius: AppRadii.lgBorder,
        ),
        child: Icon(
          Icons.pause_circle_outline_rounded,
          color: theme.brightness == Brightness.dark
              ? AppColors.amber
              : AppColors.amberAccessibleLight,
          size: 26,
        ),
      ),
      title: const Text('End study session?'),
      content: Text(
        '$remainingCount ${remainingCount == 1 ? 'card remains' : 'cards remain'} '
        'in this session.\n\n$savedNote',
        style: theme.textTheme.bodyMedium?.copyWith(color: brand.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep Studying'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
          ),
          child: const Text('Exit Session'),
        ),
      ],
    );
  }
}
