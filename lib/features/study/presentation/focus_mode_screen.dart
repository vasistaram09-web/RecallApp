import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/focus_schedule.dart';
import '../domain/focus_state.dart';
import '../providers/focus_mode_controller.dart';

/// Dedicated Focus Mode screen supporting manual timer controls, daily
/// schedules with weekday selection, 10-minute reminders, and safe,
/// permission-gated Android Do Not Disturb integration.
class FocusModeScreen extends ConsumerStatefulWidget {
  const FocusModeScreen({super.key});

  @override
  ConsumerState<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends ConsumerState<FocusModeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref.read(focusModeControllerProvider.notifier).handleLifecycleChange(state);
  }

  Future<void> _pickStartTime(FocusSchedule schedule) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: schedule.startHour,
        minute: schedule.startMinute,
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(focusModeControllerProvider.notifier).updateSchedule(
      schedule.copyWith(startHour: picked.hour, startMinute: picked.minute),
    );
  }

  Future<void> _pickEndTime(FocusSchedule schedule) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: schedule.endHour,
        minute: schedule.endMinute,
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(focusModeControllerProvider.notifier).updateSchedule(
      schedule.copyWith(endHour: picked.hour, endMinute: picked.minute),
    );
  }

  Future<void> _showDndExplanationDialog() async {
    final shouldOpen = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Do Not Disturb Access'),
        content: const Text(
          'FlashFlow can optionally ask Android for Notification Policy Access '
          'so Focus Mode can temporarily enable Priority Do Not Disturb while '
          'you study.\n\n'
          '• Alarms and emergency notifications are never silenced.\n'
          '• FlashFlow cannot block all notifications or prevent opening other apps.\n'
          '• Focus Mode still works as an in-app timer if you decline.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );

    if (shouldOpen == true && mounted) {
      await ref
          .read(focusModeControllerProvider.notifier)
          .openDndPolicySettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    final state = ref.watch(focusModeControllerProvider);
    final controller = ref.read(focusModeControllerProvider.notifier);
    final schedule = state.schedule;

    final nextStart = schedule.nextScheduledStart(DateTime.now());
    final displayDuration = state.isRunningOrPaused
        ? state.remainingDuration
        : Duration(minutes: schedule.defaultDurationMinutes);

    return Scaffold(
      appBar: AppBar(title: const Text('Focus Mode')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xxl,
          ),
          children: [
            // Hero Focus Timer Card
            AppSurfaceCard(
              padding: AppSpacing.cardPaddingLarge,
              borderRadius: AppRadii.xlBorder,
              borderColor: (state.isActive ? teal : brand.subtleBorder)
                  .withValues(alpha: state.isActive ? 0.55 : 1.0),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  brand.heroGradientStart,
                  brand.heroGradientEnd,
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (state.isActive
                              ? AppColors.teal
                              : state.isPaused
                              ? AppColors.amber
                              : Colors.white)
                          .withValues(alpha: 0.16),
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Text(
                      state.status.label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: state.isActive
                            ? AppColors.teal
                            : state.isPaused
                            ? AppColors.amber
                            : Colors.white70,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ProgressRing(
                    progress: state.progress,
                    size: 132,
                    strokeWidth: 9,
                    color: state.isPaused ? AppColors.amber : AppColors.teal,
                    trackColor: Colors.white.withValues(alpha: 0.14),
                    center: Text(
                      formatFocusCountdown(displayDuration),
                      style: theme.textTheme.headlineSmall?.tabular.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (state.isActive &&
                      state.startedAt != null &&
                      state.plannedEndAt != null)
                    Text(
                      '${DateFormat.Hm().format(state.startedAt!.toLocal())}'
                      ' → ${DateFormat.Hm().format(state.plannedEndAt!.toLocal())}',
                      style: theme.textTheme.bodyMedium?.tabular.copyWith(
                        color: const Color(0xFFD5DFEC),
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Text(
                      state.isPaused
                          ? 'Timer paused — tap Resume to continue'
                          : 'Distraction-free timer for focused study',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFD5DFEC),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),

                  // Manual controls
                  if (!state.isRunningOrPaused)
                    FlashFlowPrimaryButton(
                      label: 'Start Focus',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => controller.startFocus(
                        enableSystemDnd:
                            state.dndPermission ==
                            PermissionStatusState.granted,
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: state.isActive
                              ? FlashFlowPrimaryButton(
                                  label: 'Pause',
                                  icon: Icons.pause_rounded,
                                  onPressed: controller.pauseFocus,
                                )
                              : FlashFlowPrimaryButton(
                                  label: 'Resume',
                                  icon: Icons.play_arrow_rounded,
                                  onPressed: controller.resumeFocus,
                                ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => controller.endFocus(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            icon: const Icon(Icons.stop_rounded, size: 19),
                            label: const Text('End Focus'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            if (state.statusMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: brand.tealSoft,
                  borderRadius: AppRadii.mdBorder,
                ),
                child: Text(
                  state.statusMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: teal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),

            // Focus duration picker
            const SectionHeader(title: 'Default Focus Duration'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final minutes in const [15, 25, 45, 60])
                  ChoiceChip(
                    label: Text('${minutes}m'),
                    selected: schedule.defaultDurationMinutes == minutes,
                    onSelected: (_) => controller.updateSchedule(
                      schedule.copyWith(defaultDurationMinutes: minutes),
                    ),
                    selectedColor: brand.tealSoft,
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.lg),

            // Daily schedule card
            const SectionHeader(
              title: 'Daily Schedule',
              subtitle: 'Receive a reminder 10 minutes before you start',
            ),
            const SizedBox(height: AppSpacing.xs),
            AppSurfaceCard(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Enable Schedule'),
                      subtitle: Text(
                        schedule.enabled && nextStart != null
                            ? 'Next: ${DateFormat.E().add_Hm().format(nextStart)}'
                            : 'No scheduled sessions active',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.textMuted,
                        ),
                      ),
                      value: schedule.enabled,
                      onChanged: (enabled) => controller.updateSchedule(
                        schedule.copyWith(enabled: enabled),
                      ),
                    ),
                  ),
                  Divider(color: brand.subtleBorder),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickStartTime(schedule),
                          icon: const Icon(Icons.schedule_rounded, size: 18),
                          label: Text(
                            'Start ${formatScheduleTime(schedule.startHour, schedule.startMinute)}',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickEndTime(schedule),
                          icon: const Icon(
                            Icons.schedule_outlined,
                            size: 18,
                          ),
                          label: Text(
                            'End ${formatScheduleTime(schedule.endHour, schedule.endMinute)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (schedule.crossesMidnight) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'This schedule crosses midnight into the next day.',
                      style: theme.textTheme.labelSmall?.copyWith(color: amber),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Text('Active Weekdays', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var day = DateTime.monday;
                          day <= DateTime.sunday;
                          day++)
                        FilterChip(
                          label: Text(kWeekdayNames[day]!),
                          selected: schedule.weekdays.contains(day),
                          showCheckmark: false,
                          selectedColor: brand.tealSoft,
                          onSelected: (selected) {
                            final updated = Set<int>.from(schedule.weekdays);
                            if (selected) {
                              updated.add(day);
                            } else {
                              updated.remove(day);
                            }
                            controller.updateSchedule(
                              schedule.copyWith(weekdays: updated),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Permissions card
            const SectionHeader(title: 'Permissions & System Controls'),
            const SizedBox(height: AppSpacing.xs),
            AppSurfaceCard(
              padding: AppSpacing.cardPadding,
              child: Column(
                children: [
                  _PermissionRow(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    status: state.notificationPermission,
                    actionLabel:
                        state.notificationPermission ==
                            PermissionStatusState.granted
                        ? null
                        : 'Allow',
                    onAction: controller.requestNotificationPermission,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Divider(color: brand.subtleBorder),
                  const SizedBox(height: AppSpacing.sm),
                  _PermissionRow(
                    icon: Icons.do_not_disturb_on_outlined,
                    title: 'Android Do Not Disturb',
                    status: state.dndPermission,
                    actionLabel:
                        state.dndSupported &&
                            state.dndPermission !=
                                PermissionStatusState.granted
                        ? 'Configure'
                        : null,
                    onAction: _showDndExplanationDialog,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Focus Mode works fully as an in-app timer even without '
                    'DND access. FlashFlow never alters system DND without '
                    'your permission and never silences alarms or emergency '
                    'alerts.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.textMuted,
                    ),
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

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.status,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final PermissionStatusState status;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = switch (status) {
      PermissionStatusState.granted =>
        isDark ? AppColors.teal : AppColors.tealAccessibleLight,
      PermissionStatusState.denied =>
        isDark ? AppColors.amber : AppColors.amberAccessibleLight,
      _ => FlashFlowTheme.of(context).textMuted,
    };

    return Row(
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              Text(
                status.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}
