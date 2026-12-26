import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../domain/review_rating.dart';
import '../../domain/scheduling_result.dart';
import '../../domain/study_session_state.dart';

/// Displays the four FSRS rating actions (Again, Hard, Good, Easy) with
/// non-persisted next-interval previews and duplicate-tap protection.
class FsrsRatingBar extends StatelessWidget {
  const FsrsRatingBar({
    super.key,
    required this.onRate,
    this.isSubmitting = false,
    this.previews,
  });

  final ValueChanged<ReviewRating> onRate;
  final bool isSubmitting;
  final Map<ReviewRating, FsrsScheduleResult>? previews;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color colorFor(ReviewRating rating) {
      return switch (rating) {
        ReviewRating.again =>
          isDark ? AppColors.ratingAgainDark : AppColors.ratingAgainLight,
        ReviewRating.hard =>
          isDark ? AppColors.ratingHardDark : AppColors.ratingHardLight,
        ReviewRating.good =>
          isDark ? AppColors.ratingGoodDark : AppColors.ratingGoodLight,
        ReviewRating.easy =>
          isDark ? AppColors.ratingEasyDark : AppColors.ratingEasyLight,
      };
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isSubmitting ? 'Saving review...' : 'How well did you remember this?',
          style: theme.textTheme.labelMedium?.copyWith(
            color: FlashFlowTheme.of(context).textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Row(
          children: [
            for (var i = 0; i < ReviewRating.values.length; i++) ...[
              Expanded(
                child: _RatingButton(
                  rating: ReviewRating.values[i],
                  accentColor: colorFor(ReviewRating.values[i]),
                  intervalLabel: previews != null &&
                          previews!.containsKey(ReviewRating.values[i])
                      ? formatScheduledInterval(
                          previews![ReviewRating.values[i]]!.scheduledInterval,
                        )
                      : null,
                  enabled: !isSubmitting,
                  onTap: () => onRate(ReviewRating.values[i]),
                ),
              ),
              if (i < ReviewRating.values.length - 1)
                const SizedBox(width: AppSpacing.xs),
            ],
          ],
        ),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.rating,
    required this.accentColor,
    required this.enabled,
    required this.onTap,
    this.intervalLabel,
  });

  final ReviewRating rating;
  final Color accentColor;
  final bool enabled;
  final VoidCallback onTap;
  final String? intervalLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      button: true,
      enabled: enabled,
      label: intervalLabel != null
          ? '${rating.label}, next review in $intervalLabel'
          : rating.label,
      child: Material(
        color: accentColor.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: AppRadii.mdBorder,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadii.mdBorder,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.mdBorder,
              border: Border.all(
                color: accentColor.withValues(
                  alpha: enabled ? (isDark ? 0.48 : 0.35) : 0.18,
                ),
                width: 1.2,
              ),
            ),
            child: Opacity(
              opacity: enabled ? 1.0 : 0.55,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    rating.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (intervalLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      intervalLabel!,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.tabular.copyWith(
                        color: FlashFlowTheme.of(context).textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
