import 'focus_schedule.dart';

/// Current runtime state of Focus Mode.
enum FocusStatus {
  inactive('Inactive'),
  active('Active'),
  paused('Paused');

  const FocusStatus(this.label);

  final String label;
}

/// Generic permission status representation for notifications and Android DND.
enum PermissionStatusState {
  unknown('Unknown'),
  granted('Granted'),
  denied('Not granted'),
  unavailable('Unavailable');

  const PermissionStatusState(this.label);

  final String label;
}

/// Immutable state snapshot for Focus Mode.
class FocusModeState {
  const FocusModeState({
    this.status = FocusStatus.inactive,
    this.schedule = const FocusSchedule(),
    this.startedAt,
    this.plannedEndAt,
    this.totalDuration = const Duration(minutes: 25),
    this.remainingDuration = Duration.zero,
    this.notificationPermission = PermissionStatusState.unknown,
    this.dndPermission = PermissionStatusState.unknown,
    this.dndSupported = false,
    this.dndEnabledByApp = false,
    this.previousDndFilter,
    this.statusMessage,
  });

  final FocusStatus status;
  final FocusSchedule schedule;
  final DateTime? startedAt;
  final DateTime? plannedEndAt;
  final Duration totalDuration;
  final Duration remainingDuration;
  final PermissionStatusState notificationPermission;
  final PermissionStatusState dndPermission;
  final bool dndSupported;
  final bool dndEnabledByApp;
  final int? previousDndFilter;
  final String? statusMessage;

  bool get isActive => status == FocusStatus.active;
  bool get isPaused => status == FocusStatus.paused;
  bool get isRunningOrPaused => isActive || isPaused;

  double get progress {
    if (!isRunningOrPaused || totalDuration.inSeconds <= 0) return 0.0;
    final elapsed = totalDuration - remainingDuration;
    return (elapsed.inSeconds / totalDuration.inSeconds).clamp(0.0, 1.0);
  }

  FocusModeState copyWith({
    FocusStatus? status,
    FocusSchedule? schedule,
    DateTime? startedAt,
    bool clearStartedAt = false,
    DateTime? plannedEndAt,
    bool clearPlannedEndAt = false,
    Duration? totalDuration,
    Duration? remainingDuration,
    PermissionStatusState? notificationPermission,
    PermissionStatusState? dndPermission,
    bool? dndSupported,
    bool? dndEnabledByApp,
    int? previousDndFilter,
    bool clearPreviousDndFilter = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return FocusModeState(
      status: status ?? this.status,
      schedule: schedule ?? this.schedule,
      startedAt: clearStartedAt ? null : (startedAt ?? this.startedAt),
      plannedEndAt: clearPlannedEndAt
          ? null
          : (plannedEndAt ?? this.plannedEndAt),
      totalDuration: totalDuration ?? this.totalDuration,
      remainingDuration: remainingDuration ?? this.remainingDuration,
      notificationPermission:
          notificationPermission ?? this.notificationPermission,
      dndPermission: dndPermission ?? this.dndPermission,
      dndSupported: dndSupported ?? this.dndSupported,
      dndEnabledByApp: dndEnabledByApp ?? this.dndEnabledByApp,
      previousDndFilter: clearPreviousDndFilter
          ? null
          : (previousDndFilter ?? this.previousDndFilter),
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }
}

/// Formats a countdown timer as `MM:SS` or `HH:MM:SS`.
String formatFocusCountdown(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final m = minutes.toString().padLeft(2, '0');
  final s = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final h = hours.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
  return '$m:$s';
}
