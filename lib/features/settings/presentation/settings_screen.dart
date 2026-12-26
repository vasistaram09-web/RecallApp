import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/widgets.dart';
import '../../study/domain/voice_language.dart';
import '../../study/providers/voice_assistant_controller.dart';

/// Module 1 Settings screen featuring live System / Light / Dark theme switching.
///
/// Additional study, FSRS, and data preferences will be added in Module 10.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final voiceState = ref.watch(voiceAssistantControllerProvider);
    final voiceController = ref.read(voiceAssistantControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            const SectionHeader(
              title: 'Appearance',
              subtitle: 'Choose how FlashFlow looks on this device',
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme Mode', style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded, size: 18),
                          label: Text('System'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded, size: 18),
                          label: Text('Light'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded, size: 18),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selection) {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(selection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
              title: 'Study Tools',
              subtitle: 'Voice Assistant and Focus Mode preferences',
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Voice Assistant'),
                      subtitle: Text(
                        'Read questions and answers aloud during study sessions',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.textMuted,
                        ),
                      ),
                      value: voiceState.isEnabled,
                      onChanged: voiceController.setEnabled,
                    ),
                  ),
                  if (voiceState.isEnabled) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text('Voice Language', style: theme.textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<VoiceLanguage>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment<VoiceLanguage>(
                            value: VoiceLanguage.english,
                            label: Text('English'),
                          ),
                          ButtonSegment<VoiceLanguage>(
                            value: VoiceLanguage.tamil,
                            label: Text('Tamil'),
                          ),
                        ],
                        selected: {voiceState.language},
                        onSelectionChanged: (selection) {
                          voiceController.setLanguage(selection.first);
                        },
                      ),
                    ),
                    if (voiceState.statusMessage != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        voiceState.statusMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.textMuted,
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Divider(color: brand.subtleBorder),
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.do_not_disturb_on_outlined),
                      title: const Text('Focus Mode'),
                      subtitle: const Text(
                        'Timer, daily schedules, reminders & DND access',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(AppRoutes.focus),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(title: 'About'),
            const SizedBox(height: AppSpacing.sm),
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FlashFlowLogo(
                    size: 46,
                    showWordmark: true,
                    showTagline: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: brand.subtleBorder),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Version', style: theme.textTheme.bodyMedium),
                      Text(
                        AppConstants.appVersion,
                        style: theme.textTheme.titleSmall?.tabular,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Storage', style: theme.textTheme.bodyMedium),
                      Text(
                        'Offline-first (SQLite)',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
