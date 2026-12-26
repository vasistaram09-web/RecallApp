import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme_extension.dart';
import '../../app/theme/app_tokens.dart';

/// Bordered surface card that follows FlashFlow's flat-elevated aesthetic
/// with optional tactile press animation.
class AppSurfaceCard extends StatefulWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.borderRadius = AppRadii.lgBorder,
    this.color,
    this.borderColor,
    this.gradient,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color? color;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<AppSurfaceCard> createState() => _AppSurfaceCardState();
}

class _AppSurfaceCardState extends State<AppSurfaceCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final brand = FlashFlowTheme.of(context);
    final effectiveBorder = widget.borderColor ?? brand.subtleBorder;

    final decoration = BoxDecoration(
      color: widget.gradient == null
          ? (widget.color ?? brand.cardSurface)
          : null,
      gradient: widget.gradient,
      borderRadius: widget.borderRadius,
      border: Border.all(color: effectiveBorder),
    );

    final content = Padding(padding: widget.padding, child: widget.child);

    if (widget.onTap == null) {
      return Semantics(
        label: widget.semanticLabel,
        container: widget.semanticLabel != null,
        child: DecoratedBox(decoration: decoration, child: content),
      );
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _pressed ? 0.982 : 1.0,
        duration: AppDurations.fast,
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: decoration,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: _setPressed,
              borderRadius: widget.borderRadius,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
