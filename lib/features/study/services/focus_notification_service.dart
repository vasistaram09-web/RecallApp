import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/focus_schedule.dart';

/// Deterministic IDs so rescheduling always replaces existing notifications
/// instead of creating duplicates.
abstract final class FocusNotificationIds {
  static const int reminderBeforeStart = 1001;
  static const int sessionStart = 1002;
  static const int sessionComplete = 1003;
}

/// Abstraction over local notifications so tests can verify scheduling without
/// platform channels.
abstract interface class FocusNotificationService {
  Future<bool> initialize();

  Future<bool> hasPermission();

  Future<bool> requestPermission();

  Future<void> scheduleForFocusSchedule(
    FocusSchedule schedule, {
    DateTime? now,
  });

  Future<void> scheduleCompletionNotification({
    required DateTime endTime,
    required bool enabled,
  });

  Future<void> cancelCompletionNotification();

  Future<void> cancelAllFocusNotifications();
}

/// Real `flutter_local_notifications` implementation for offline reminders.
class LocalFocusNotificationService implements FocusNotificationService {
  LocalFocusNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'flashflow_focus_channel';
  static const _channelName = 'Focus Mode Reminders';
  static const _channelDescription =
      'Local reminders for scheduled FlashFlow focus sessions.';

  static const _androidDetails = AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDescription,
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _notificationDetails = NotificationDetails(
    android: _androidDetails,
  );

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      tz_data.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    try {
      await initialize();
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl == null) return false;
      final enabled = await androidImpl.areNotificationsEnabled();
      return enabled ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await initialize();
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl == null) return false;
      final granted = await androidImpl.requestNotificationsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> scheduleForFocusSchedule(
    FocusSchedule schedule, {
    DateTime? now,
  }) async {
    try {
      await initialize();
      // Cancel outdated schedule notifications first to avoid duplicates.
      await _plugin.cancel(id: FocusNotificationIds.reminderBeforeStart);
      await _plugin.cancel(id: FocusNotificationIds.sessionStart);

      if (!schedule.enabled || schedule.weekdays.isEmpty) {
        return;
      }

      final reference = now ?? DateTime.now();
      final nextStart = schedule.nextScheduledStart(reference);
      final nextReminder = schedule.nextReminderTime(reference);

      if (nextReminder != null) {
        await _plugin.zonedSchedule(
          id: FocusNotificationIds.reminderBeforeStart,
          title: 'Focus session in ${schedule.reminderMinutesBefore} minutes',
          body: 'Get ready to review your flashcards distraction-free.',
          scheduledDate: tz.TZDateTime.from(nextReminder, tz.local),
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }

      if (nextStart != null) {
        await _plugin.zonedSchedule(
          id: FocusNotificationIds.sessionStart,
          title: 'Focus Mode scheduled now',
          body: 'Open FlashFlow to start your study session.',
          scheduledDate: tz.TZDateTime.from(nextStart, tz.local),
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Safe fallback when notifications are denied or unsupported.
    }
  }

  @override
  Future<void> scheduleCompletionNotification({
    required DateTime endTime,
    required bool enabled,
  }) async {
    try {
      await initialize();
      await _plugin.cancel(id: FocusNotificationIds.sessionComplete);
      if (!enabled || !endTime.isAfter(DateTime.now())) return;

      await _plugin.zonedSchedule(
        id: FocusNotificationIds.sessionComplete,
        title: 'Focus session complete',
        body: 'Great job staying focused! Take a short break.',
        scheduledDate: tz.TZDateTime.from(endTime, tz.local),
        notificationDetails: _notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Non-fatal fallback.
    }
  }

  @override
  Future<void> cancelCompletionNotification() async {
    try {
      await _plugin.cancel(id: FocusNotificationIds.sessionComplete);
    } catch (_) {
      // Ignore.
    }
  }

  @override
  Future<void> cancelAllFocusNotifications() async {
    try {
      await _plugin.cancel(id: FocusNotificationIds.reminderBeforeStart);
      await _plugin.cancel(id: FocusNotificationIds.sessionStart);
      await _plugin.cancel(id: FocusNotificationIds.sessionComplete);
    } catch (_) {
      // Ignore.
    }
  }
}
