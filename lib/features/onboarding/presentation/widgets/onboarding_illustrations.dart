import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Page 1 artwork: layered geometric floating flashcards orbiting the
/// FlashFlow mark with subtle Teal & Amber atmospheric rings.
class WelcomeArtwork extends StatelessWidget {
  const WelcomeArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      width: 260,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft concentric orbital rings
          Container(
            width: 224,
            height: 224,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.teal.withValues(alpha: isDark ? 0.16 : 0.22),
              ),
              gradient: RadialGradient(
                colors: [
                  AppColors.teal.withValues(alpha: isDark ? 0.14 : 0.12),
                  AppColors.teal.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          Container(
            width: 158,
            height: 158,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.amber.withValues(alpha: isDark ? 0.20 : 0.28),
              ),
            ),
          ),
          // Background angled Amber accent card
          Transform.translate(
            offset: const Offset(28, 6),
            child: Transform.rotate(
              angle: 0.16,
              child: Container(
                width: 112,
                height: 136,
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: isDark ? 0.85 : 0.9),
                  borderRadius: AppRadii.xlBorder,
                ),
              ),
            ),
          ),
          // Foreground angled Navy card
          Transform.translate(
            offset: const Offset(-10, -2),
            child: Transform.rotate(
              angle: -0.07,
              child: Container(
                width: 126,
                height: 152,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: AppRadii.xlBorder,
                  border: Border.all(
                    color: AppColors.teal.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FlashFlowLogo(size: 56),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: 64,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: AppRadii.pillBorder,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 42,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        borderRadius: AppRadii.pillBorder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Floating streak spark badge
          Positioned(
            top: 22,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: brand.cardSurface,
                borderRadius: AppRadii.pillBorder,
                border: Border.all(color: brand.subtleBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 14,
                    color: isDark ? AppColors.teal : AppColors.tealAccessibleLight,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'FSRS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating retention dot badge
          Positioned(
            bottom: 24,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: brand.cardSurface,
                borderRadius: AppRadii.pillBorder,
                border: Border.all(color: brand.subtleBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Offline-first',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 2 artwork: clean stack of example subject decks (Programming,
/// Mathematics, Vocabulary).
class DecksShowcaseArtwork extends StatelessWidget {
  const DecksShowcaseArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          _DeckPreviewTile(
            icon: Icons.code_rounded,
            title: 'Programming',
            subtitle: 'Algorithms · Flutter · Dart',
            accent: AppColors.teal,
            badgeText: '12 due',
          ),
          SizedBox(height: AppSpacing.xs + 2),
          _DeckPreviewTile(
            icon: Icons.functions_rounded,
            title: 'Mathematics',
            subtitle: 'Linear Algebra · Calculus',
            accent: AppColors.amber,
            badgeText: '8 due',
          ),
          SizedBox(height: AppSpacing.xs + 2),
          _DeckPreviewTile(
            icon: Icons.translate_rounded,
            title: 'Vocabulary',
            subtitle: 'Idioms · Academic Terms',
            accent: Color(0xFF4F7DF3),
            badgeText: '15 due',
          ),
        ],
      ),
    );
  }
}

class _DeckPreviewTile extends StatelessWidget {
  const _DeckPreviewTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.badgeText,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final String badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      borderRadius: AppRadii.lgBorder,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: AppRadii.mdBorder,
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: brand.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: AppRadii.pillBorder,
            ),
            child: Text(
              badgeText,
              style: theme.textTheme.labelSmall?.tabular.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.brightness == Brightness.dark
                    ? accent
                    : AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 3 artwork: custom-painted retention curve contrasting rapid natural
/// forgetting against FlashFlow's spaced review boosts.
class ForgettingCurveArtwork extends StatelessWidget {
  const ForgettingCurveArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: AppSurfaceCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm + 2,
        ),
        borderRadius: AppRadii.xlBorder,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Memory Retention',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(color: brand.textMuted, label: 'Fade'),
                    const SizedBox(width: AppSpacing.xs + 2),
                    const _LegendDot(color: AppColors.teal, label: 'Flow'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 128,
              width: double.infinity,
              child: CustomPaint(
                painter: _ForgettingCurvePainter(
                  gridColor: brand.subtleBorder,
                  fadeColor: brand.textMuted.withValues(alpha: 0.55),
                  accentColor: isDark
                      ? AppColors.teal
                      : AppColors.tealAccessibleLight,
                  nodeHighlight: AppColors.amber,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Day 1',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Rev 1',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Rev 2',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Mastered',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ForgettingCurvePainter extends CustomPainter {
  const _ForgettingCurvePainter({
    required this.gridColor,
    required this.fadeColor,
    required this.accentColor,
    required this.nodeHighlight,
  });

  final Color gridColor;
  final Color fadeColor;
  final Color accentColor;
  final Color nodeHighlight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle horizontal guide lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final fraction in const [0.18, 0.52, 0.86]) {
      final y = h * fraction;
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Target retention threshold line (dashed feel via segments)
    final targetY = h * 0.34;
    final targetPaint = Paint()
      ..color = nodeHighlight.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    for (double x = 0; x < w; x += 10) {
      canvas.drawLine(
        Offset(x, targetY),
        Offset(math.min(x + 5, w), targetY),
        targetPaint,
      );
    }

    // Natural forgetting decay curve (dashed grey)
    final fadePath = Path()..moveTo(0, h * 0.14);
    for (double i = 1; i <= 40; i++) {
      final t = i / 40;
      final x = w * t;
      final y = h * (0.14 + 0.72 * (1 - math.exp(-3.4 * t)));
      fadePath.lineTo(x, y);
    }
    canvas.drawPath(
      fadePath,
      Paint()
        ..color = fadeColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // FlashFlow spaced repetition sawtooth with lengthening intervals
    final spacedPath = Path()..moveTo(0, h * 0.14);
    final segments = [
      (0.0, 0.24, 2.0),
      (0.24, 0.56, 1.05),
      (0.56, 1.0, 0.55),
    ];
    final reviewPoints = <Offset>[];

    for (final seg in segments) {
      final (start, end, decayRate) = seg;
      const steps = 16;
      for (var s = 1; s <= steps; s++) {
        final localT = s / steps;
        final x = w * (start + (end - start) * localT);
        final drop = 0.21 * (1 - math.exp(-decayRate * localT * 2.2));
        final y = h * (0.14 + drop);
        spacedPath.lineTo(x, y);
      }
      if (end < 1.0) {
        final rx = w * end;
        final ryBottom =
            h * (0.14 + 0.21 * (1 - math.exp(-decayRate * 2.2)));
        reviewPoints.add(Offset(rx, ryBottom));
        spacedPath.lineTo(rx, h * 0.14);
      }
    }

    canvas.drawPath(
      spacedPath,
      Paint()
        ..color = accentColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Amber dots marking timely FSRS review boosts
    for (final pt in reviewPoints) {
      canvas.drawCircle(pt, 5.5, Paint()..color = nodeHighlight);
      canvas.drawCircle(pt, 2.5, Paint()..color = AppColors.navy);
    }
  }

  @override
  bool shouldRepaint(covariant _ForgettingCurvePainter oldDelegate) {
    return oldDelegate.gridColor != gridColor ||
        oldDelegate.fadeColor != fadeColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.nodeHighlight != nodeHighlight;
  }
}

/// Page 4 artwork: visual breakdown of FSRS's four ratings (Again, Hard, Good,
/// Easy) and how each steers the next review interval.
class SmartRatingsArtwork extends StatelessWidget {
  const SmartRatingsArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = FlashFlowTheme.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _RatingInfoCard(
                  label: 'Again',
                  hint: 'Review soon',
                  interval: '1m',
                  color: brand.ratingAgain,
                  icon: Icons.replay_rounded,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _RatingInfoCard(
                  label: 'Hard',
                  hint: 'Shorter gap',
                  interval: '6m',
                  color: brand.ratingHard,
                  icon: Icons.psychology_alt_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _RatingInfoCard(
                  label: 'Good',
                  hint: 'Ideal pace',
                  interval: '10m',
                  color: brand.ratingGood,
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _RatingInfoCard(
                  label: 'Easy',
                  hint: 'Bigger leap',
                  interval: '4d+',
                  color: brand.ratingEasy,
                  icon: Icons.rocket_launch_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingInfoCard extends StatelessWidget {
  const _RatingInfoCard({
    required this.label,
    required this.hint,
    required this.interval,
    required this.color,
    required this.icon,
  });

  final String label;
  final String hint;
  final String interval;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      borderRadius: AppRadii.lgBorder,
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: AppRadii.smBorder,
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              Text(
                interval,
                style: theme.textTheme.labelMedium?.tabular.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: brand.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
