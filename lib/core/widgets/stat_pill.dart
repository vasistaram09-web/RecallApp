import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_theme_extension.dart';
import '../../app/theme/app_tokens.dart';

/// Compact metric badge used across Today, Decks, and Analytics screens.
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.accentColor,
    this.backgroundColor,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? accentColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final effectiveAccent = accentColor ?? theme.colorScheme.primary;
    final effectiveBg = backgroundColor ?? brand.cardSurface;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: AppRadii.mdBorder,
        border: Border.all(color: brand.subtleBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: effectiveAccent.withValues(alpha: 0.14),
                borderRadius: AppRadii.smBorder,
              ),
              child: Icon(icon, size: 16, color: effectiveAccent),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.tabular.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: brand.textMuted,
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
