import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/study/domain/voice_command.dart';
import 'package:flashflow/features/study/domain/voice_language.dart';
import 'package:flashflow/features/study/domain/voice_state.dart';
import 'package:flashflow/features/study/providers/voice_assistant_controller.dart';
import 'package:flashflow/features/study/services/stt_service.dart';
import 'package:flashflow/features/study/services/tts_service.dart';

class _FakeTtsService implements TtsService {
  bool initialized = true;
  Set<VoiceLanguage> availableLanguages = {
    VoiceLanguage.english,
    VoiceLanguage.tamil,
  };
  final List<String> spoken = [];
  int stopCalls = 0;
  int pauseCalls = 0;
  bool disposed = false;
  VoiceLanguage? currentLanguage;
  void Function(TtsStatus status, String? message)? _listener;

  @override
  void setStatusListener(
    void Function(TtsStatus status, String? message)? listener,
  ) {
    _listener = listener;
  }

  @override
  Future<bool> initialize() async => initialized;

  @override
  Future<bool> isLanguageAvailable(VoiceLanguage language) async =>
      availableLanguages.contains(language);

  @override
  Future<bool> setLanguage(VoiceLanguage language) async {
    if (!availableLanguages.contains(language)) return false;
    currentLanguage = language;
    return true;
  }

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    _listener?.call(TtsStatus.speaking, null);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    _listener?.call(TtsStatus.paused, null);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _listener?.call(TtsStatus.idle, null);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    _listener = null;
  }
}

class _FakeSttService implements SttService {
  bool initResult = true;
  bool permissionGranted = true;
  bool startResult = true;
  bool listening = false;
  void Function(String status)? _onStatus;
  void Function(String error)? _onError;
  void Function(String words, bool isFinal)? _onResult;

  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    _onStatus = onStatus;
    _onError = onError;
    return initResult;
  }

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> startListening({
    required VoiceLanguage language,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async {
    if (!startResult) return false;
    listening = true;
    _onResult = onResult;
    return true;
  }

  void emitResult(String words, {bool isFinal = true}) {
    _onResult?.call(words, isFinal);
  }

  void emitError(String error) {
    _onError?.call(error);
  }

  void emitStatus(String status) {
    _onStatus?.call(status);
  }

  @override
  Future<void> stopListening() async {
    listening = false;
  }

  @override
  Future<void> cancel() async {
    listening = false;
  }

  @override
  Future<void> dispose() async {
    listening = false;
  }
}

void main() {
  group('VoiceLanguage & VoiceCommand parsing', () {
    test('parses English and Tamil language codes safely', () {
      expect(VoiceLanguage.fromCode('en-US'), VoiceLanguage.english);
      expect(VoiceLanguage.fromCode('ta-IN'), VoiceLanguage.tamil);
      expect(VoiceLanguage.fromCode('ta'), VoiceLanguage.tamil);
      expect(VoiceLanguage.fromCode(null), VoiceLanguage.english);
    });

    test('parses supported commands and ignores rating words', () {
      expect(parseVoiceCommand('Repeat question'), VoiceCommand.repeatQuestion);
      expect(parseVoiceCommand('Show answer!'), VoiceCommand.showAnswer);
      expect(parseVoiceCommand('repeat answer'), VoiceCommand.repeatAnswer);
      expect(parseVoiceCommand('next card'), VoiceCommand.nextCard);
      expect(parseVoiceCommand('Stop speaking'), VoiceCommand.stopSpeaking);
      expect(parseVoiceCommand('start listening'), VoiceCommand.startListening);
      expect(parseVoiceCommand('பதிலை காட்டு'), VoiceCommand.showAnswer);

      // Rating words must NEVER trigger automatic commands.
      expect(parseVoiceCommand('again'), isNull);
      expect(parseVoiceCommand('hard'), isNull);
      expect(parseVoiceCommand('good'), isNull);
      expect(parseVoiceCommand('easy'), isNull);
      expect(parseVoiceCommand('random speech'), isNull);
    });
  });

  group('VoiceAssistantController', () {
    late AppDatabase db;
    late _FakeTtsService fakeTts;
    late _FakeSttService fakeStt;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      fakeTts = _FakeTtsService();
      fakeStt = _FakeSttService();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          ttsServiceProvider.overrideWithValue(fakeTts),
          sttServiceProvider.overrideWithValue(fakeStt),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('speaks question/answer, pauses, stops, and handles missing Tamil voice',
        () async {
      final controller = container.read(
        voiceAssistantControllerProvider.notifier,
      );

      await controller.speakQuestion('What is Flutter?');
      expect(fakeTts.spoken, ['What is Flutter?']);
      expect(
        container.read(voiceAssistantControllerProvider).ttsStatus,
        TtsStatus.speaking,
      );

      await controller.pauseSpeaking();
      expect(fakeTts.pauseCalls, 1);
      expect(
        container.read(voiceAssistantControllerProvider).ttsStatus,
        TtsStatus.paused,
      );

      await controller.stopSpeaking();
      expect(
        container.read(voiceAssistantControllerProvider).ttsStatus,
        TtsStatus.idle,
      );

      // Unavailable Tamil voice falls back gracefully.
      fakeTts.availableLanguages = {VoiceLanguage.english};
      await controller.setLanguage(VoiceLanguage.tamil);
      final langState = container.read(voiceAssistantControllerProvider);
      expect(langState.language, VoiceLanguage.tamil);
      expect(langState.isSelectedLanguageAvailable, isFalse);
      expect(langState.statusMessage, contains('Tamil'));
    });

    test('handles mic permission denial, timeout, and rule-compliant commands',
        () async {
      final controller = container.read(
        voiceAssistantControllerProvider.notifier,
      );

      // Permission denied
      fakeStt.permissionGranted = false;
      await controller.startListening(
        isAnswerRevealed: false,
        isCardRated: false,
        onShowAnswer: () {},
        onRepeatQuestion: () {},
        onRepeatAnswer: () {},
        onNextCard: () {},
      );
      expect(
        container.read(voiceAssistantControllerProvider).sttStatus,
        SttStatus.permissionDenied,
      );

      // Permission granted + recognition + commands
      fakeStt.permissionGranted = true;
      var shown = false;
      var repeatedQ = false;
      var repeatedA = false;
      var movedNext = false;

      await controller.startListening(
        isAnswerRevealed: false,
        isCardRated: false,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(
        container.read(voiceAssistantControllerProvider).sttStatus,
        SttStatus.listening,
      );

      // Timeout error
      fakeStt.emitError('error_speech_timeout');
      expect(
        container.read(voiceAssistantControllerProvider).statusMessage,
        contains('No speech detected'),
      );

      // Commands respect study rules
      controller.handleTranscript(
        'repeat answer',
        isAnswerRevealed: false,
        isCardRated: false,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(repeatedA, isFalse);

      controller.handleTranscript(
        'next card',
        isAnswerRevealed: true,
        isCardRated: false,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(movedNext, isFalse);

      controller.handleTranscript(
        'show answer',
        isAnswerRevealed: false,
        isCardRated: false,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(shown, isTrue);

      controller.handleTranscript(
        'repeat question',
        isAnswerRevealed: true,
        isCardRated: false,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(repeatedQ, isTrue);

      controller.handleTranscript(
        'next card',
        isAnswerRevealed: true,
        isCardRated: true,
        onShowAnswer: () => shown = true,
        onRepeatQuestion: () => repeatedQ = true,
        onRepeatAnswer: () => repeatedA = true,
        onNextCard: () => movedNext = true,
      );
      expect(movedNext, isTrue);
    });
  });
}
