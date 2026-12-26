import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../constants/app_constants.dart';

/// Geometric vector mark for FlashFlow: layered flowing cards in Teal and Amber
/// anchored over a deep Navy rounded tile.
class FlashFlowLogo extends StatelessWidget {
  const FlashFlowLogo({
    super.key,
    this.size = 44,
    this.showWordmark = false,
    this.showTagline = false,
  });

  final double size;
  final bool showWordmark;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FlashFlowMarkPainter()),
    );

    if (!showWordmark) return mark;

    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppConstants.appName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            if (showTagline)
              Text(
                AppConstants.tagline,
                style: theme.textTheme.bodySmall?.copyWith(
                  letterSpacing: 0.1,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _FlashFlowMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final tileRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(s * 0.27),
    );

    // Navy rounded background tile
    final bgPaint = Paint()..color = AppColors.navy;
    canvas.drawRRect(tileRect, bgPaint);

    // Subtle back card (Amber accent, angled slightly right)
    canvas.save();
    canvas.translate(s * 0.54, s * 0.50);
    canvas.rotate(0.22);
    final backCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.44, height: s * 0.52),
      Radius.circular(s * 0.10),
    );
    canvas.drawRRect(backCard, Paint()..color = AppColors.amber);
    canvas.restore();

    // Front card (Teal accent, angled slightly left)
    canvas.save();
    canvas.translate(s * 0.45, s * 0.50);
    canvas.rotate(-0.14);
    final frontCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.46, height: s * 0.54),
      Radius.circular(s * 0.10),
    );
    canvas.drawRRect(frontCard, Paint()..color = AppColors.teal);

    // Crisp flow chevron/spark inside front card
    final linePaint = Paint()
      ..color = AppColors.navy
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(-s * 0.09, -s * 0.06)
      ..lineTo(s * 0.08, -s * 0.06)
      ..moveTo(-s * 0.09, s * 0.07)
      ..lineTo(s * 0.02, s * 0.07);
    canvas.drawPath(path, linePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
