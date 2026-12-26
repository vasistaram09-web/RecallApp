import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/study_card_view_model.dart';

/// Displays the current flashcard question and smoothly reveals the answer
/// when [isAnswerRevealed] transitions to `true`.
///
/// Both sections scroll inside the available height so long prompts and
/// answers never overflow on compact Android screens.
class StudyFlashcardView extends StatelessWidget {
  const StudyFlashcardView({
    super.key,
    required this.content,
    required this.isAnswerRevealed,
    required this.accentColor,
  });

  final StudyCardContent content;
  final bool isAnswerRevealed;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final answerAccent = isDark
        ? AppColors.teal
        : AppColors.tealAccessibleLight;

    return SingleChildScrollView(
      key: ValueKey('study-card-scroll-${content.cardId}'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question card (always visible)
          AppSurfaceCard(
            padding: AppSpacing.cardPaddingLarge,
            borderRadius: AppRadii.xlBorder,
            borderColor: accentColor.withValues(alpha: isDark ? 0.38 : 0.30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: AppRadii.pillBorder,
                      ),
                      child: Text(
                        'QUESTION',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SelectableText(
                  content.question,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          // Answer card (hidden until user taps Show Answer)
          AnimatedSize(
            duration: AppDurations.cardFlip,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppDurations.normal,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final slide = Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: isAnswerRevealed
                  ? Padding(
                      key: ValueKey('answer-${content.cardId}'),
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: AppSurfaceCard(
                        padding: AppSpacing.cardPaddingLarge,
                        borderRadius: AppRadii.xlBorder,
                        color: isDark
                            ? AppColors.tealContainerDark.withValues(
                                alpha: 0.45,
                              )
                            : AppColors.tealContainerLight.withValues(
                                alpha: 0.55,
                              ),
                        borderColor: answerAccent.withValues(
                          alpha: isDark ? 0.45 : 0.35,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: answerAccent.withValues(
                                  alpha: isDark ? 0.22 : 0.14,
                                ),
                                borderRadius: AppRadii.pillBorder,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline_rounded,
                                    size: 13,
                                    color: answerAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'ANSWER',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: answerAccent,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SelectableText(
                              content.answer,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurface,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Padding(
                      key: ValueKey('hidden-${content.cardId}'),
                      padding: const EdgeInsets.only(top: AppSpacing.lg),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.visibility_off_outlined,
                            size: 16,
                            color: brand.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Think of the answer, then tap Show Answer',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: brand.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
