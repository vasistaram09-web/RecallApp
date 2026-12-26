import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/study/domain/focus_schedule.dart';
import 'package:flashflow/features/study/domain/focus_state.dart';
import 'package:flashflow/features/study/providers/focus_mode_controller.dart';
import 'package:flashflow/features/study/services/dnd_service.dart';
import 'package:flashflow/features/study/services/focus_notification_service.dart';

class _FakeNotificationService implements FocusNotificationService {
  bool permissionGranted = true;
  int scheduleCalls = 0;
  int cancelAllCalls = 0;
  int completionScheduled = 0;
  int completionCanceled = 0;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<void> scheduleForFocusSchedule(
    FocusSchedule schedule, {
    DateTime? now,
  }) async {
    scheduleCalls++;
  }

  @override
  Future<void> scheduleCompletionNotification({
    required DateTime endTime,
    required bool enabled,
  }) async {
    if (enabled) completionScheduled++;
  }

  @override
  Future<void> cancelCompletionNotification() async {
    completionCanceled++;
  }

  @override
  Future<void> cancelAllFocusNotifications() async {
    cancelAllCalls++;
  }
}

class _FakeDndService implements DndService {
  bool supported = true;
  bool accessGranted = false;
  int currentFilter = 1; // INTERRUPTION_FILTER_ALL
  int enableCalls = 0;
  int? lastRestoredFilter;

  @override
  bool get isSupported => supported;

  @override
  Future<bool> hasPolicyAccess() async => accessGranted;

  @override
  Future<void> openPolicyAccessSettings() async {}

  @override
  Future<int?> getCurrentInterruptionFilter() async =>
      accessGranted ? currentFilter : null;

  @override
  Future<bool> enablePriorityDnd() async {
    if (!accessGranted) return false;
    enableCalls++;
    currentFilter = 2; // INTERRUPTION_FILTER_PRIORITY
    return true;
  }

  @override
  Future<bool> restoreInterruptionFilter(int? previousFilter) async {
    if (!accessGranted || previousFilter == null) return false;
    lastRestoredFilter = previousFilter;
    currentFilter = previousFilter;
    return true;
  }
}

void main() {
  group('FocusSchedule pure logic', () {
    test('JSON serialization round-trips accurately', () {
      const schedule = FocusSchedule(
        enabled: true,
        startHour: 22,
        startMinute: 30,
        endHour: 6,
        endMinute: 15,
        weekdays: {DateTime.monday, DateTime.wednesday, DateTime.sunday},
        defaultDurationMinutes: 45,
      );
      final restored = FocusSchedule.fromJsonString(schedule.toJsonString());
      expect(restored.enabled, isTrue);
      expect(restored.startHour, 22);
      expect(restored.startMinute, 30);
      expect(restored.endHour, 6);
      expect(restored.endMinute, 15);
      expect(restored.weekdays, {
        DateTime.monday,
        DateTime.wednesday,
        DateTime.sunday,
      });
      expect(restored.defaultDurationMinutes, 45);
      expect(restored.crossesMidnight, isTrue);
    });

    test('handles overnight schedule across Sunday -> Monday boundary', () {
      const schedule = FocusSchedule(
        enabled: true,
        startHour: 22,
        startMinute: 0,
        endHour: 6,
        endMinute: 0,
        weekdays: {DateTime.sunday},
      );
      // Sunday 23:00 -> active
      expect(schedule.isWithinSchedule(DateTime(2026, 12, 27, 23, 0)), isTrue);
      // Monday 05:30 -> still active from Sunday overnight window
      expect(schedule.isWithinSchedule(DateTime(2026, 12, 28, 5, 30)), isTrue);
      // Monday 06:00 -> ended
      expect(schedule.isWithinSchedule(DateTime(2026, 12, 28, 6, 0)), isFalse);
    });

    test('computes 10-minute reminder and skips stale reminder', () {
      const schedule = FocusSchedule(
        enabled: true,
        startHour: 19,
        startMinute: 0,
        endHour: 20,
        endMinute: 0,
        weekdays: {DateTime.monday, DateTime.tuesday},
        reminderMinutesBefore: 10,
      );
      // Monday 18:00 -> reminder at Monday 18:50
      final mon18 = DateTime(2026, 12, 28, 18, 0);
      expect(
        schedule.nextReminderTime(mon18),
        DateTime(2026, 12, 28, 18, 50),
      );
      // Monday 18:55 -> stale Monday reminder skipped -> Tuesday 18:50
      final mon1855 = DateTime(2026, 12, 28, 18, 55);
      expect(
        schedule.nextReminderTime(mon1855),
        DateTime(2026, 12, 29, 18, 50),
      );
    });

    test('formats countdown cleanly', () {
      expect(formatFocusCountdown(const Duration(seconds: 45)), '00:45');
      expect(
        formatFocusCountdown(const Duration(minutes: 25, seconds: 5)),
        '25:05',
      );
      expect(
        formatFocusCountdown(
          const Duration(hours: 1, minutes: 2, seconds: 3),
        ),
        '01:02:03',
      );
    });
  });

  group('FocusModeController', () {
    late AppDatabase db;
    late _FakeNotificationService fakeNotif;
    late _FakeDndService fakeDnd;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      fakeNotif = _FakeNotificationService();
      fakeDnd = _FakeDndService();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          focusNotificationServiceProvider.overrideWithValue(fakeNotif),
          dndServiceProvider.overrideWithValue(fakeDnd),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('start, pause, resume, end lifecycle and DND restore safety', () async {
      final controller = container.read(focusModeControllerProvider.notifier);
      fakeDnd.accessGranted = true;
      await controller.refreshPermissions();

      await controller.startFocus(
        duration: const Duration(minutes: 10),
        enableSystemDnd: true,
      );
      var state = container.read(focusModeControllerProvider);
      expect(state.status, FocusStatus.active);
      expect(state.dndEnabledByApp, isTrue);
      expect(fakeDnd.enableCalls, 1);
      expect(state.previousDndFilter, 1);

      await controller.pauseFocus();
      state = container.read(focusModeControllerProvider);
      expect(state.status, FocusStatus.paused);
      expect(fakeNotif.completionCanceled, greaterThan(0));

      await controller.resumeFocus();
      state = container.read(focusModeControllerProvider);
      expect(state.status, FocusStatus.active);

      await controller.endFocus();
      state = container.read(focusModeControllerProvider);
      expect(state.status, FocusStatus.inactive);
      expect(state.dndEnabledByApp, isFalse);
      expect(fakeDnd.lastRestoredFilter, 1);
    });

    test('works as in-app timer when DND permission is denied', () async {
      final controller = container.read(focusModeControllerProvider.notifier);
      fakeDnd.accessGranted = false;
      await controller.refreshPermissions();

      await controller.startFocus(
        duration: const Duration(minutes: 15),
        enableSystemDnd: true,
      );
      final state = container.read(focusModeControllerProvider);
      expect(state.status, FocusStatus.active);
      expect(state.dndEnabledByApp, isFalse);
      expect(fakeDnd.enableCalls, 0);

      await controller.endFocus();
    });

    test('updating schedule cancels old notifications and reschedules once',
        () async {
      final controller = container.read(focusModeControllerProvider.notifier);
      await controller.updateSchedule(
        const FocusSchedule(
          enabled: true,
          startHour: 18,
          startMinute: 0,
          endHour: 19,
          endMinute: 0,
        ),
      );
      expect(fakeNotif.scheduleCalls, 1);

      await controller.updateSchedule(
        const FocusSchedule(enabled: false),
      );
      expect(fakeNotif.cancelAllCalls, 1);
    });
  });
}
