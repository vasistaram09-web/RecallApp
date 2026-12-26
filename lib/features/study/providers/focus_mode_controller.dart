import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/data/settings_providers.dart';
import '../domain/focus_schedule.dart';
import '../domain/focus_state.dart';
import '../services/dnd_service.dart';
import '../services/focus_notification_service.dart';

/// Persistence keys stored in the existing `app_settings` SQLite table.
abstract final class FocusSettingKeys {
  static const String scheduleJson = 'focus_schedule_json';
  static const String activeSessionJson = 'focus_active_session_json';
}

/// Provides the [FocusNotificationService] (overridable in tests).
final focusNotificationServiceProvider = Provider<FocusNotificationService>((
  ref,
) {
  return LocalFocusNotificationService();
});

/// Provides the [DndService] (overridable in tests).
final dndServiceProvider = Provider<DndService>((ref) {
  return AndroidDndService();
});

/// Manages Focus Mode timer lifecycle, schedule persistence, local reminders,
/// and permission-gated Android DND integration.
class FocusModeController extends Notifier<FocusModeState> {
  Timer? _ticker;
  bool _disposed = false;

  @override
  FocusModeState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _cancelTicker();
    });

    Future.microtask(_initialize);
    return const FocusModeState();
  }

  Future<void> _initialize() async {
    if (_disposed) return;

    final settings = ref.read(settingsRepositoryProvider);
    FocusSchedule schedule = const FocusSchedule();
    String? activeRaw;

    try {
      final scheduleRaw = await settings.readSetting(
        FocusSettingKeys.scheduleJson,
      );
      schedule = FocusSchedule.fromJsonString(scheduleRaw);
      activeRaw = await settings.readSetting(FocusSettingKeys.activeSessionJson);
    } catch (_) {
      // Fall back to defaults safely.
    }

    if (_disposed) return;

    state = state.copyWith(
      schedule: schedule,
      totalDuration: Duration(minutes: schedule.defaultDurationMinutes),
    );

    await refreshPermissions();
    if (_disposed) return;

    // Restore any active or paused focus session saved before restart.
    await _restoreSessionSnapshot(activeRaw);
  }

  Future<void> _restoreSessionSnapshot(String? raw) async {
    if (raw == null || raw.trim().isEmpty || _disposed) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final statusName = map['status'] as String?;
      final startedMs = map['startedAtMs'] as int?;
      final plannedEndMs = map['plannedEndAtMs'] as int?;
      final totalSeconds = (map['totalSeconds'] as num?)?.toInt() ?? 1500;
      final pausedRemainingSeconds =
          (map['pausedRemainingSeconds'] as num?)?.toInt();
      final dndEnabledByApp = map['dndEnabledByApp'] as bool? ?? false;
      final previousDndFilter = (map['previousDndFilter'] as num?)?.toInt();

      final totalDuration = Duration(seconds: totalSeconds);

      if (statusName == FocusStatus.paused.name &&
          pausedRemainingSeconds != null &&
          pausedRemainingSeconds > 0) {
        state = state.copyWith(
          status: FocusStatus.paused,
          startedAt: startedMs != null
              ? DateTime.fromMillisecondsSinceEpoch(startedMs)
              : null,
          totalDuration: totalDuration,
          remainingDuration: Duration(seconds: pausedRemainingSeconds),
          dndEnabledByApp: dndEnabledByApp,
          previousDndFilter: previousDndFilter,
        );
        return;
      }

      if (statusName == FocusStatus.active.name && plannedEndMs != null) {
        final plannedEnd = DateTime.fromMillisecondsSinceEpoch(plannedEndMs);
        final remaining = plannedEnd.difference(DateTime.now());
        if (remaining > Duration.zero) {
          state = state.copyWith(
            status: FocusStatus.active,
            startedAt: startedMs != null
                ? DateTime.fromMillisecondsSinceEpoch(startedMs)
                : null,
            plannedEndAt: plannedEnd,
            totalDuration: totalDuration,
            remainingDuration: remaining,
            dndEnabledByApp: dndEnabledByApp,
            previousDndFilter: previousDndFilter,
          );
          _startTicker();
        } else {
          // Session finished while the app was closed.
          await _completeAndCleanup(
            previousDndFilter: previousDndFilter,
            dndEnabledByApp: dndEnabledByApp,
            message: 'Previous focus session completed.',
          );
        }
      }
    } catch (_) {
      await _clearSessionSnapshot();
    }
  }

  Future<void> refreshPermissions() async {
    if (_disposed) return;

    final notifService = ref.read(focusNotificationServiceProvider);
    final dndService = ref.read(dndServiceProvider);

    bool notifGranted = false;
    try {
      notifGranted = await notifService.hasPermission();
    } catch (_) {
      notifGranted = false;
    }

    final dndSupported = dndService.isSupported;
    bool dndGranted = false;
    if (dndSupported) {
      try {
        dndGranted = await dndService.hasPolicyAccess();
      } catch (_) {
        dndGranted = false;
      }
    }

    if (_disposed) return;
    state = state.copyWith(
      notificationPermission: notifGranted
          ? PermissionStatusState.granted
          : PermissionStatusState.denied,
      dndSupported: dndSupported,
      dndPermission: !dndSupported
          ? PermissionStatusState.unavailable
          : (dndGranted
                ? PermissionStatusState.granted
                : PermissionStatusState.denied),
    );
  }

  Future<bool> requestNotificationPermission() async {
    final notifService = ref.read(focusNotificationServiceProvider);
    final granted = await notifService.requestPermission();
    if (_disposed) return granted;

    state = state.copyWith(
      notificationPermission: granted
          ? PermissionStatusState.granted
          : PermissionStatusState.denied,
      statusMessage: granted
          ? 'Notifications enabled for focus reminders.'
          : 'Notification permission denied. Focus timer still works in-app.',
    );

    if (granted && state.schedule.enabled) {
      await notifService.scheduleForFocusSchedule(state.schedule);
    }
    return granted;
  }

  Future<void> openDndPolicySettings() async {
    await ref.read(dndServiceProvider).openPolicyAccessSettings();
  }

  Future<void> startFocus({
    Duration? duration,
    bool enableSystemDnd = false,
  }) async {
    if (_disposed) return;

    final targetDuration =
        duration ?? Duration(minutes: state.schedule.defaultDurationMinutes);
    final now = DateTime.now();
    final plannedEnd = now.add(targetDuration);

    int? previousFilter;
    bool dndChanged = false;
    if (enableSystemDnd) {
      final dnd = ref.read(dndServiceProvider);
      if (dnd.isSupported && await dnd.hasPolicyAccess()) {
        previousFilter = await dnd.getCurrentInterruptionFilter();
        dndChanged = await dnd.enablePriorityDnd();
      }
    }

    if (_disposed) return;
    state = state.copyWith(
      status: FocusStatus.active,
      startedAt: now,
      plannedEndAt: plannedEnd,
      totalDuration: targetDuration,
      remainingDuration: targetDuration,
      dndEnabledByApp: dndChanged,
      previousDndFilter: dndChanged ? previousFilter : null,
      clearPreviousDndFilter: !dndChanged,
      statusMessage: dndChanged
          ? 'Focus Mode active with Do Not Disturb enabled.'
          : 'Focus Mode started.',
    );

    _startTicker();
    await _persistSessionSnapshot();
    await ref
        .read(focusNotificationServiceProvider)
        .scheduleCompletionNotification(
          endTime: plannedEnd,
          enabled:
              state.schedule.completionNotificationEnabled &&
              state.notificationPermission == PermissionStatusState.granted,
        );
  }

  Future<void> pauseFocus() async {
    if (_disposed || !state.isActive) return;
    _cancelTicker();

    final remaining = _computeRemaining();
    if (remaining <= Duration.zero) {
      await endFocus(completed: true);
      return;
    }

    state = state.copyWith(
      status: FocusStatus.paused,
      remainingDuration: remaining,
      clearPlannedEndAt: true,
      statusMessage: 'Focus Mode paused.',
    );

    await ref
        .read(focusNotificationServiceProvider)
        .cancelCompletionNotification();
    await _persistSessionSnapshot();
  }

  Future<void> resumeFocus() async {
    if (_disposed || !state.isPaused) return;
    final remaining = state.remainingDuration;
    if (remaining <= Duration.zero) {
      await endFocus(completed: true);
      return;
    }

    final newEnd = DateTime.now().add(remaining);
    state = state.copyWith(
      status: FocusStatus.active,
      plannedEndAt: newEnd,
      statusMessage: 'Focus Mode resumed.',
    );

    _startTicker();
    await _persistSessionSnapshot();
    await ref
        .read(focusNotificationServiceProvider)
        .scheduleCompletionNotification(
          endTime: newEnd,
          enabled:
              state.schedule.completionNotificationEnabled &&
              state.notificationPermission == PermissionStatusState.granted,
        );
  }

  Future<void> endFocus({bool completed = false}) async {
    if (_disposed) return;
    _cancelTicker();
    await _completeAndCleanup(
      previousDndFilter: state.previousDndFilter,
      dndEnabledByApp: state.dndEnabledByApp,
      message: completed
          ? 'Focus session complete! Great work.'
          : 'Focus Mode ended.',
    );
  }

  Future<void> _completeAndCleanup({
    required int? previousDndFilter,
    required bool dndEnabledByApp,
    required String message,
  }) async {
    if (dndEnabledByApp && previousDndFilter != null) {
      await ref
          .read(dndServiceProvider)
          .restoreInterruptionFilter(previousDndFilter);
    }

    await ref
        .read(focusNotificationServiceProvider)
        .cancelCompletionNotification();
    await _clearSessionSnapshot();

    if (_disposed) return;
    state = state.copyWith(
      status: FocusStatus.inactive,
      clearStartedAt: true,
      clearPlannedEndAt: true,
      remainingDuration: Duration.zero,
      totalDuration: Duration(minutes: state.schedule.defaultDurationMinutes),
      dndEnabledByApp: false,
      clearPreviousDndFilter: true,
      statusMessage: message,
    );
  }

  Future<void> updateSchedule(FocusSchedule schedule) async {
    if (_disposed) return;

    state = state.copyWith(
      schedule: schedule,
      totalDuration: state.isRunningOrPaused
          ? state.totalDuration
          : Duration(minutes: schedule.defaultDurationMinutes),
      clearStatusMessage: true,
    );

    try {
      await ref
          .read(settingsRepositoryProvider)
          .saveSetting(
            key: FocusSettingKeys.scheduleJson,
            value: schedule.toJsonString(),
          );
    } catch (_) {
      // Non-fatal.
    }

    final notifService = ref.read(focusNotificationServiceProvider);
    if (schedule.enabled && schedule.weekdays.isNotEmpty) {
      await notifService.scheduleForFocusSchedule(schedule);
    } else {
      await notifService.cancelAllFocusNotifications();
    }
  }

  /// Called when the app returns to foreground so countdown and permissions
  /// stay accurate after backgrounding, screen lock, or timezone changes.
  Future<void> handleLifecycleChange(AppLifecycleState lifecycleState) async {
    if (_disposed) return;
    if (lifecycleState == AppLifecycleState.resumed) {
      await refreshPermissions();
      if (state.isActive) {
        final remaining = _computeRemaining();
        if (remaining <= Duration.zero) {
          await endFocus(completed: true);
        } else {
          state = state.copyWith(remainingDuration: remaining);
        }
      }
    }
  }

  Duration _computeRemaining() {
    final end = state.plannedEndAt;
    if (end == null) return Duration.zero;
    final diff = end.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  void _startTicker() {
    // Always cancel any existing timer before starting a new one so there are
    // never duplicate periodic tasks.
    _cancelTicker();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || !state.isActive) {
        _cancelTicker();
        return;
      }
      final remaining = _computeRemaining();
      if (remaining <= Duration.zero) {
        unawaited(endFocus(completed: true));
      } else {
        state = state.copyWith(remainingDuration: remaining);
      }
    });
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _persistSessionSnapshot() async {
    try {
      final json = jsonEncode({
        'status': state.status.name,
        'startedAtMs': state.startedAt?.millisecondsSinceEpoch,
        'plannedEndAtMs': state.plannedEndAt?.millisecondsSinceEpoch,
        'totalSeconds': state.totalDuration.inSeconds,
        'pausedRemainingSeconds': state.isPaused
            ? state.remainingDuration.inSeconds
            : null,
        'dndEnabledByApp': state.dndEnabledByApp,
        'previousDndFilter': state.previousDndFilter,
      });
      await ref
          .read(settingsRepositoryProvider)
          .saveSetting(key: FocusSettingKeys.activeSessionJson, value: json);
    } catch (_) {
      // Non-fatal.
    }
  }

  Future<void> _clearSessionSnapshot() async {
    try {
      await ref
          .read(settingsRepositoryProvider)
          .saveSetting(key: FocusSettingKeys.activeSessionJson, value: '');
    } catch (_) {
      // Non-fatal.
    }
  }
}

final focusModeControllerProvider =
    NotifierProvider<FocusModeController, FocusModeState>(
      FocusModeController.new,
    );
