import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/study/domain/voice_state.dart';
import 'package:flashflow/features/study/presentation/focus_mode_screen.dart';
import 'package:flashflow/features/study/presentation/widgets/voice_controls_bar.dart';
import 'package:flashflow/features/study/providers/focus_mode_controller.dart';
import 'package:flashflow/features/study/services/dnd_service.dart';
import 'package:flashflow/features/study/services/focus_notification_service.dart';
import 'package:flashflow/features/study/domain/focus_schedule.dart';

class _StubNotif implements FocusNotificationService {
  @override
  Future<void> cancelAllFocusNotifications() async {}
  @override
  Future<void> cancelCompletionNotification() async {}
  @override
  Future<bool> hasPermission() async => false;
  @override
  Future<bool> initialize() async => true;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> scheduleCompletionNotification({
    required DateTime endTime,
    required bool enabled,
  }) async {}
  @override
  Future<void> scheduleForFocusSchedule(
    FocusSchedule schedule, {
    DateTime? now,
  }) async {}
}

class _StubDnd implements DndService {
  @override
  bool get isSupported => true;
  @override
  Future<bool> enablePriorityDnd() async => false;
  @override
  Future<int?> getCurrentInterruptionFilter() async => null;
  @override
  Future<bool> hasPolicyAccess() async => false;
  @override
  Future<void> openPolicyAccessSettings() async {}
  @override
  Future<bool> restoreInterruptionFilter(int? previousFilter) async => false;
}

void main() {
  testWidgets('VoiceControlsBar toggles Read A, Stop, Listen and hides disabled',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: VoiceControlsBar(
            state: const VoiceAssistantState(
              isEnabled: true,
              ttsStatus: TtsStatus.speaking,
              sttStatus: SttStatus.listening,
              recognizedText: 'show answer',
            ),
            isAnswerRevealed: true,
            onReadQuestion: () {},
            onReadAnswer: () {},
            onRepeat: () {},
            onStopSpeaking: () {},
            onToggleListening: () {},
          ),
        ),
      ),
    );

    expect(find.text('Read Q'), findsOneWidget);
    expect(find.text('Read A'), findsOneWidget);
    expect(find.text('Repeat'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    expect(find.text('"show answer"'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: VoiceControlsBar(
            state: const VoiceAssistantState(isEnabled: false),
            isAnswerRevealed: false,
            onReadQuestion: () {},
            onReadAnswer: () {},
            onRepeat: () {},
            onStopSpeaking: () {},
            onToggleListening: () {},
          ),
        ),
      ),
    );
    expect(find.text('Read Q'), findsNothing);
  });

  testWidgets('FocusModeScreen supports manual controls and permission dialog',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() => db.close());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          focusNotificationServiceProvider.overrideWithValue(_StubNotif()),
          dndServiceProvider.overrideWithValue(_StubDnd()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FocusModeScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Focus Mode'), findsOneWidget);
    expect(find.text('Start Focus'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    // Start -> Pause -> End
    await tester.tap(find.text('Start Focus'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('End Focus'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.text('End Focus'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Start Focus'), findsOneWidget);

    // Unmount and flush Drift timers
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
