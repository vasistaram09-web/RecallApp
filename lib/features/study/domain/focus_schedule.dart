import 'dart:convert';

/// Short labels indexed by `DateTime.weekday` (`1 = Monday` .. `7 = Sunday`).
const Map<int, String> kWeekdayShortLabels = {
  DateTime.monday: 'M',
  DateTime.tuesday: 'T',
  DateTime.wednesday: 'W',
  DateTime.thursday: 'T',
  DateTime.friday: 'F',
  DateTime.saturday: 'S',
  DateTime.sunday: 'S',
};

/// Human-readable full names indexed by `DateTime.weekday`.
const Map<int, String> kWeekdayNames = {
  DateTime.monday: 'Mon',
  DateTime.tuesday: 'Tue',
  DateTime.wednesday: 'Wed',
  DateTime.thursday: 'Thu',
  DateTime.friday: 'Fri',
  DateTime.saturday: 'Sat',
  DateTime.sunday: 'Sun',
};

/// Immutable persisted schedule configuration for Focus Mode.
class FocusSchedule {
  const FocusSchedule({
    this.enabled = false,
    this.startHour = 19,
    this.startMinute = 0,
    this.endHour = 20,
    this.endMinute = 0,
    this.weekdays = const {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    },
    this.reminderMinutesBefore = 10,
    this.completionNotificationEnabled = true,
    this.defaultDurationMinutes = 25,
  });

  final bool enabled;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;

  /// Active weekdays using `DateTime.monday` (1) through `DateTime.sunday` (7).
  final Set<int> weekdays;
  final int reminderMinutesBefore;
  final bool completionNotificationEnabled;
  final int defaultDurationMinutes;

  int get startTotalMinutes => startHour * 60 + startMinute;
  int get endTotalMinutes => endHour * 60 + endMinute;

  /// Returns `true` when the configured end time wraps past midnight
  /// (for example, `22:00` to `06:00`).
  bool get crossesMidnight => endTotalMinutes <= startTotalMinutes;

  /// Total duration of one scheduled focus window.
  Duration get scheduledWindowDuration {
    final minutes = crossesMidnight
        ? (24 * 60 - startTotalMinutes) + endTotalMinutes
        : endTotalMinutes - startTotalMinutes;
    return Duration(minutes: minutes <= 0 ? 60 : minutes);
  }

  /// Returns `true` if [now] falls within an enabled focus schedule window,
  /// safely handling schedules that cross midnight.
  bool isWithinSchedule(DateTime now) {
    if (!enabled || weekdays.isEmpty) return false;

    final currentMinutes = now.hour * 60 + now.minute;
    if (!crossesMidnight) {
      return weekdays.contains(now.weekday) &&
          currentMinutes >= startTotalMinutes &&
          currentMinutes < endTotalMinutes;
    }

    // Overnight schedule: either late evening on a selected weekday, OR
    // early morning following a selected weekday.
    if (currentMinutes >= startTotalMinutes) {
      return weekdays.contains(now.weekday);
    }
    if (currentMinutes < endTotalMinutes) {
      final previousWeekday =
          now.weekday == DateTime.monday ? DateTime.sunday : now.weekday - 1;
      return weekdays.contains(previousWeekday);
    }
    return false;
  }

  /// Computes the next local [DateTime] when a scheduled focus session starts
  /// strictly after [from], or `null` if disabled / no weekdays selected.
  DateTime? nextScheduledStart(DateTime from) {
    if (!enabled || weekdays.isEmpty) return null;

    final baseDay = DateTime(from.year, from.month, from.day);
    for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final candidateDay = baseDay.add(Duration(days: dayOffset));
      if (!weekdays.contains(candidateDay.weekday)) continue;

      final candidate = DateTime(
        candidateDay.year,
        candidateDay.month,
        candidateDay.day,
        startHour,
        startMinute,
      );
      if (candidate.isAfter(from)) {
        return candidate;
      }
    }
    return null;
  }

  /// Computes the next reminder timestamp [reminderMinutesBefore] minutes
  /// before the next scheduled focus session start.
  ///
  /// If the nearest session's reminder time has already passed, looks ahead to
  /// the following occurrence so no stale reminder is scheduled.
  DateTime? nextReminderTime(DateTime from) {
    if (!enabled || weekdays.isEmpty || reminderMinutesBefore <= 0) {
      return null;
    }

    var searchFrom = from;
    for (var attempt = 0; attempt < 2; attempt++) {
      final start = nextScheduledStart(searchFrom);
      if (start == null) return null;
      final reminder = start.subtract(Duration(minutes: reminderMinutesBefore));
      if (reminder.isAfter(from)) {
        return reminder;
      }
      searchFrom = start;
    }
    return null;
  }

  FocusSchedule copyWith({
    bool? enabled,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    Set<int>? weekdays,
    int? reminderMinutesBefore,
    bool? completionNotificationEnabled,
    int? defaultDurationMinutes,
  }) {
    return FocusSchedule(
      enabled: enabled ?? this.enabled,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      endHour: endHour ?? this.endHour,
      endMinute: endMinute ?? this.endMinute,
      weekdays: weekdays ?? this.weekdays,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      completionNotificationEnabled:
          completionNotificationEnabled ?? this.completionNotificationEnabled,
      defaultDurationMinutes:
          defaultDurationMinutes ?? this.defaultDurationMinutes,
    );
  }

  String toJsonString() {
    return jsonEncode({
      'enabled': enabled,
      'startHour': startHour,
      'startMinute': startMinute,
      'endHour': endHour,
      'endMinute': endMinute,
      'weekdays': weekdays.toList()..sort(),
      'reminderMinutesBefore': reminderMinutesBefore,
      'completionNotificationEnabled': completionNotificationEnabled,
      'defaultDurationMinutes': defaultDurationMinutes,
    });
  }

  static FocusSchedule fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const FocusSchedule();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawWeekdays = (map['weekdays'] as List<dynamic>?)
              ?.whereType<num>()
              .map((v) => v.toInt())
              .where((d) => d >= DateTime.monday && d <= DateTime.sunday)
              .toSet() ??
          const {
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
            DateTime.friday,
          };

      return FocusSchedule(
        enabled: map['enabled'] as bool? ?? false,
        startHour: ((map['startHour'] as num?)?.toInt() ?? 19).clamp(0, 23),
        startMinute: ((map['startMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        endHour: ((map['endHour'] as num?)?.toInt() ?? 20).clamp(0, 23),
        endMinute: ((map['endMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        weekdays: rawWeekdays,
        reminderMinutesBefore:
            ((map['reminderMinutesBefore'] as num?)?.toInt() ?? 10)
                .clamp(0, 120),
        completionNotificationEnabled:
            map['completionNotificationEnabled'] as bool? ?? true,
        defaultDurationMinutes:
            ((map['defaultDurationMinutes'] as num?)?.toInt() ?? 25)
                .clamp(5, 240),
      );
    } catch (_) {
      return const FocusSchedule();
    }
  }
}

/// Formats an hour/minute pair into a clean 24-hour label (`09:05`, `19:00`).
String formatScheduleTime(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
}
