import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../domain/voice_state.dart';

/// Compact, accessible Voice Assistant toolbar embedded in the Study Session.
class VoiceControlsBar extends StatelessWidget {
  const VoiceControlsBar({
    super.key,
    required this.state,
    required this.isAnswerRevealed,
    required this.onReadQuestion,
    required this.onReadAnswer,
    required this.onRepeat,
    required this.onStopSpeaking,
    required this.onToggleListening,
    this.onShowAnswer,
  });

  final VoiceAssistantState state;
  final bool isAnswerRevealed;
  final VoidCallback onReadQuestion;
  final VoidCallback onReadAnswer;
  final VoidCallback onRepeat;
  final VoidCallback onStopSpeaking;
  final VoidCallback onToggleListening;
  final VoidCallback? onShowAnswer;

  @override
  Widget build(BuildContext context) {
    if (!state.isEnabled) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: AppSpacing.xs - 2,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: AppRadii.lgBorder,
        border: Border.all(
          color: state.isListening
              ? amber.withValues(alpha: 0.65)
              : state.isSpeaking
              ? teal.withValues(alpha: 0.65)
              : brand.subtleBorder,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _VoiceChipButton(
                  icon: Icons.record_voice_over_outlined,
                  label: 'Read Q',
                  tooltip: 'Read question aloud',
                  color: teal,
                  onTap: onReadQuestion,
                ),
                if (isAnswerRevealed) ...[
                  const SizedBox(width: 6),
                  _VoiceChipButton(
                    icon: Icons.volume_up_outlined,
                    label: 'Read A',
                    tooltip: 'Read answer aloud',
                    color: teal,
                    onTap: onReadAnswer,
                  ),
                ],
                const SizedBox(width: 6),
                _VoiceChipButton(
                  icon: Icons.replay_rounded,
                  label: 'Repeat',
                  tooltip: 'Repeat last spoken text',
                  color: brand.textSecondary,
                  onTap: onRepeat,
                ),
                if (state.isSpeaking || state.isPaused) ...[
                  const SizedBox(width: 6),
                  _VoiceChipButton(
                    icon: Icons.stop_rounded,
                    label: 'Stop',
                    tooltip: 'Stop speaking',
                    color: theme.colorScheme.error,
                    onTap: onStopSpeaking,
                  ),
                ],
                const SizedBox(width: 6),
                _VoiceChipButton(
                  icon: state.isListening
                      ? Icons.mic_off_rounded
                      : Icons.mic_none_rounded,
                  label: state.isListening ? 'Listening' : 'Listen',
                  tooltip: state.isListening
                      ? 'Stop listening'
                      : 'Start listening for answer or command',
                  color: state.isListening ? amber : teal,
                  highlighted: state.isListening,
                  onTap: onToggleListening,
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: brand.tealSoft,
                    borderRadius: AppRadii.pillBorder,
                  ),
                  child: Text(
                    state.language.shortLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (state.recognizedText.trim().isNotEmpty ||
              state.statusMessage != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  state.isListening
                      ? Icons.graphic_eq_rounded
                      : Icons.info_outline_rounded,
                  size: 13,
                  color: state.isListening ? amber : brand.textMuted,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    state.recognizedText.trim().isNotEmpty
                        ? '"${state.recognizedText.trim()}"'
                        : state.statusMessage!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: state.isListening ? amber : brand.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _VoiceChipButton extends StatelessWidget {
  const _VoiceChipButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: highlighted
                ? color.withValues(alpha: 0.22)
                : color.withValues(alpha: 0.08),
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: color.withValues(alpha: highlighted ? 0.65 : 0.24),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
