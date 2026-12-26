import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../domain/card_state.dart';

/// Returns a concise, user-facing label for a card's learning state.
String cardStateLabel(CardState state) {
  return switch (state) {
    CardState.newCard => 'New',
    CardState.learning => 'Learning',
    CardState.review => 'Review',
    CardState.relearning => 'Relearning',
  };
}

/// Returns a human-readable due date label without exposing internal
/// database timestamps or FSRS fields.
String formatCardDueStatus(DateTime dueDate, {DateTime? now}) {
  final current = (now ?? DateTime.now()).toLocal();
  final localDue = dueDate.toLocal();
  final diff = localDue.difference(current);

  if (diff.inMinutes <= 0) {
    final overdueMinutes = diff.inMinutes.abs();
    if (overdueMinutes < 60) {
      return 'Due now';
    }
    final overdueHours = diff.inHours.abs();
    if (overdueHours < 24) {
      return 'Overdue by ${overdueHours}h';
    }
    final overdueDays = diff.inDays.abs();
    return overdueDays == 1 ? 'Overdue by 1 day' : 'Overdue by ${overdueDays}d';
  }

  if (diff.inMinutes < 60) {
    return 'Due in ${diff.inMinutes}m';
  }
  if (diff.inHours < 24) {
    return 'Due in ${diff.inHours}h';
  }

  final currentDate = DateTime(current.year, current.month, current.day);
  final dueCalendarDate = DateTime(
    localDue.year,
    localDue.month,
    localDue.day,
  );
  final dayDiff = dueCalendarDate.difference(currentDate).inDays;

  if (dayDiff == 0) {
    return 'Due today at ${DateFormat.Hm().format(localDue)}';
  }
  if (dayDiff == 1) {
    return 'Due tomorrow';
  }
  return 'Due ${DateFormat.yMMMd().format(localDue)}';
}

/// Compact semantic badge displaying a flashcard's current learning state.
class CardStateBadge extends StatelessWidget {
  const CardStateBadge({
    super.key,
    required this.state,
  });

  final CardState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (Color color, IconData icon) = switch (state) {
      CardState.newCard => (
        isDark ? AppColors.teal : AppColors.tealAccessibleLight,
        Icons.auto_awesome_outlined,
      ),
      CardState.learning => (
        isDark ? AppColors.amber : AppColors.amberAccessibleLight,
        Icons.school_outlined,
      ),
      CardState.review => (
        isDark ? AppColors.ratingEasyDark : AppColors.ratingEasyLight,
        Icons.verified_outlined,
      ),
      CardState.relearning => (
        isDark ? AppColors.amber : AppColors.ratingHardLight,
        Icons.refresh_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: AppRadii.pillBorder,
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            cardStateLabel(state),
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
