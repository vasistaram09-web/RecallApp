import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/data/settings_providers.dart';
import '../domain/voice_command.dart';
import '../domain/voice_language.dart';
import '../domain/voice_state.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';

/// Persistence keys stored in the existing `app_settings` SQLite table.
abstract final class VoiceSettingKeys {
  static const String enabled = 'voice_assistant_enabled';
  static const String language = 'voice_preferred_language';
}

/// Provides the [TtsService] implementation (overridable in tests).
final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = FlutterTtsService();
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});

/// Provides the [SttService] implementation (overridable in tests).
final sttServiceProvider = Provider<SttService>((ref) {
  final service = SpeechToTextService();
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});

/// Manages Voice Assistant preferences, TTS playback, speech recognition,
/// and safe voice command dispatch that never bypasses study rules.
class VoiceAssistantController extends Notifier<VoiceAssistantState> {
  bool _disposed = false;
  String? _lastSpokenText;

  @override
  VoiceAssistantState build() {
    _disposed = false;
    final tts = ref.watch(ttsServiceProvider);
    final stt = ref.watch(sttServiceProvider);
    tts.setStatusListener((status, message) {
      if (_disposed) return;
      state = state.copyWith(
        ttsStatus: status,
        statusMessage: message,
        clearStatusMessage: message == null,
      );
    });

    ref.onDispose(() {
      _disposed = true;
      tts.setStatusListener(null);
      unawaited(tts.stop());
      unawaited(stt.cancel());
    });

    Future.microtask(_loadPreferences);
    return const VoiceAssistantState();
  }

  Future<void> _loadPreferences() async {
    if (_disposed) return;
    try {
      final settings = ref.read(settingsRepositoryProvider);
      final enabledRaw = await settings.readSetting(VoiceSettingKeys.enabled);
      final languageRaw = await settings.readSetting(VoiceSettingKeys.language);
      if (_disposed) return;

      final enabled = enabledRaw == null ? true : enabledRaw == 'true';
      final language = VoiceLanguage.fromCode(languageRaw);

      state = state.copyWith(
        isEnabled: enabled,
        language: language,
      );
    } catch (_) {
      // Keep safe defaults if settings cannot be read yet.
    }
  }

  Future<void> setEnabled(bool enabled) async {
    if (!enabled) {
      await stopAll();
    }
    state = state.copyWith(
      isEnabled: enabled,
      clearStatusMessage: true,
    );
    try {
      await ref
          .read(settingsRepositoryProvider)
          .saveSetting(key: VoiceSettingKeys.enabled, value: enabled.toString());
    } catch (_) {
      // Do not crash UI if persistence temporarily fails.
    }
  }

  Future<void> setLanguage(VoiceLanguage language) async {
    await stopSpeaking();
    state = state.copyWith(
      language: language,
      clearStatusMessage: true,
    );

    try {
      await ref
          .read(settingsRepositoryProvider)
          .saveSetting(key: VoiceSettingKeys.language, value: language.localeId);
    } catch (_) {
      // Non-fatal.
    }

    final tts = ref.read(ttsServiceProvider);
    final available = await tts.isLanguageAvailable(language);
    if (_disposed) return;

    if (available) {
      await tts.setLanguage(language);
      if (_disposed) return;
      state = state.copyWith(
        isSelectedLanguageAvailable: true,
        statusMessage: '${language.label} voice ready.',
      );
    } else {
      state = state.copyWith(
        isSelectedLanguageAvailable: false,
        statusMessage:
            '${language.label} voice is not installed on this device. '
            'You can still study normally.',
      );
    }
  }

  Future<void> speakQuestion(String question) => _speak(question);

  Future<void> speakAnswer(String answer) => _speak(answer);

  Future<void> repeatLast(String fallbackText) async {
    final text = (_lastSpokenText != null && _lastSpokenText!.trim().isNotEmpty)
        ? _lastSpokenText!
        : fallbackText;
    await _speak(text);
  }

  Future<void> _speak(String text) async {
    if (_disposed || !state.isEnabled) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final tts = ref.read(ttsServiceProvider);
    final initialized = await tts.initialize();
    if (_disposed) return;

    if (!initialized) {
      state = state.copyWith(
        isTtsAvailable: false,
        ttsStatus: TtsStatus.unavailable,
        statusMessage: 'Text-to-speech is unavailable on this device.',
      );
      return;
    }

    final langAvailable = await tts.isLanguageAvailable(state.language);
    if (_disposed) return;

    if (!langAvailable) {
      state = state.copyWith(
        isSelectedLanguageAvailable: false,
        ttsStatus: TtsStatus.unavailable,
        statusMessage:
            '${state.language.label} voice is not available on this device.',
      );
      return;
    }

    await tts.setLanguage(state.language);
    if (_disposed) return;

    // Ensure listening stops so TTS audio isn't captured as a voice command.
    if (state.isListening) {
      await stopListening();
      if (_disposed) return;
    }

    _lastSpokenText = trimmed;
    state = state.copyWith(
      isTtsAvailable: true,
      isSelectedLanguageAvailable: true,
      ttsStatus: TtsStatus.speaking,
      clearStatusMessage: true,
    );
    await tts.speak(trimmed);
  }

  Future<void> pauseSpeaking() async {
    if (!state.isSpeaking) return;
    await ref.read(ttsServiceProvider).pause();
    if (_disposed) return;
    state = state.copyWith(ttsStatus: TtsStatus.paused);
  }

  Future<void> stopSpeaking() async {
    await ref.read(ttsServiceProvider).stop();
    if (_disposed) return;
    if (state.ttsStatus == TtsStatus.speaking ||
        state.ttsStatus == TtsStatus.paused) {
      state = state.copyWith(ttsStatus: TtsStatus.idle);
    }
  }

  Future<void> startListening({
    required bool isAnswerRevealed,
    required bool isCardRated,
    required VoidCallback onShowAnswer,
    required VoidCallback onRepeatQuestion,
    required VoidCallback onRepeatAnswer,
    required VoidCallback onNextCard,
  }) async {
    if (_disposed || !state.isEnabled) return;

    // Stop speech before opening the microphone to avoid self-triggering.
    if (state.isSpeaking || state.isPaused) {
      await stopSpeaking();
      if (_disposed) return;
    }

    final stt = ref.read(sttServiceProvider);
    final ok = await stt.initialize(
      onStatus: (status) {
        if (_disposed) return;
        if (status == 'done' || status == 'notListening') {
          state = state.copyWith(sttStatus: SttStatus.idle);
        }
      },
      onError: (error) {
        if (_disposed) return;
        final lower = error.toLowerCase();
        final isTimeout = lower.contains('timeout') || lower.contains('no_match');
        state = state.copyWith(
          sttStatus: SttStatus.error,
          statusMessage: isTimeout
              ? 'No speech detected. Tap Listen to try again.'
              : 'Speech recognition error. Please try again.',
        );
      },
    );
    if (_disposed) return;

    if (!ok) {
      final permitted = await stt.hasPermission();
      if (_disposed) return;
      state = state.copyWith(
        isSttAvailable: false,
        sttStatus:
            permitted ? SttStatus.unavailable : SttStatus.permissionDenied,
        statusMessage: permitted
            ? 'Speech recognition is not available on this device.'
            : 'Microphone permission denied. Voice input is optional.',
      );
      return;
    }

    final hasPerm = await stt.hasPermission();
    if (_disposed) return;
    if (!hasPerm) {
      state = state.copyWith(
        sttStatus: SttStatus.permissionDenied,
        statusMessage:
            'Microphone permission is required for voice input. '
            'You can continue using manual controls.',
      );
      return;
    }

    state = state.copyWith(
      isSttAvailable: true,
      sttStatus: SttStatus.listening,
      recognizedText: '',
      clearLastCommand: true,
      clearStatusMessage: true,
    );

    final started = await stt.startListening(
      language: state.language,
      onResult: (words, isFinal) {
        if (_disposed) return;
        state = state.copyWith(recognizedText: words);
        if (isFinal) {
          state = state.copyWith(sttStatus: SttStatus.idle);
          handleTranscript(
            words,
            isAnswerRevealed: isAnswerRevealed,
            isCardRated: isCardRated,
            onShowAnswer: onShowAnswer,
            onRepeatQuestion: onRepeatQuestion,
            onRepeatAnswer: onRepeatAnswer,
            onNextCard: onNextCard,
          );
        }
      },
    );

    if (_disposed) return;
    if (!started) {
      state = state.copyWith(
        sttStatus: SttStatus.error,
        statusMessage: 'Could not start listening. Please try again.',
      );
    }
  }

  Future<void> stopListening() async {
    await ref.read(sttServiceProvider).stopListening();
    if (_disposed) return;
    if (state.isListening) {
      state = state.copyWith(sttStatus: SttStatus.idle);
    }
  }

  /// Parses [transcript] and executes only safe, rule-compliant study commands.
  ///
  /// Never submits an FSRS rating automatically.
  VoiceCommand? handleTranscript(
    String transcript, {
    required bool isAnswerRevealed,
    required bool isCardRated,
    required VoidCallback onShowAnswer,
    required VoidCallback onRepeatQuestion,
    required VoidCallback onRepeatAnswer,
    required VoidCallback onNextCard,
  }) {
    final command = parseVoiceCommand(transcript);
    if (command == null) {
      return null;
    }

    state = state.copyWith(lastCommand: command, recognizedText: transcript);

    switch (command) {
      case VoiceCommand.repeatQuestion:
        onRepeatQuestion();
      case VoiceCommand.showAnswer:
        if (!isAnswerRevealed) {
          onShowAnswer();
        }
      case VoiceCommand.repeatAnswer:
        if (isAnswerRevealed) {
          onRepeatAnswer();
        } else {
          state = state.copyWith(
            statusMessage: 'Reveal the answer first before reading it aloud.',
          );
        }
      case VoiceCommand.nextCard:
        if (isCardRated) {
          onNextCard();
        } else {
          state = state.copyWith(
            statusMessage:
                'Choose a rating manually before moving to the next card.',
          );
        }
      case VoiceCommand.stopSpeaking:
        unawaited(stopSpeaking());
      case VoiceCommand.startListening:
        // Already triggered via voice flow; no recursive call.
        break;
    }
    return command;
  }

  Future<void> stopAll() async {
    await stopSpeaking();
    await ref.read(sttServiceProvider).cancel();
    if (_disposed) return;
    state = state.copyWith(
      ttsStatus: TtsStatus.idle,
      sttStatus: SttStatus.idle,
    );
  }

  void clearStatusMessage() {
    if (_disposed) return;
    state = state.copyWith(clearStatusMessage: true);
  }
}

final voiceAssistantControllerProvider =
    NotifierProvider<VoiceAssistantController, VoiceAssistantState>(
      VoiceAssistantController.new,
    );
