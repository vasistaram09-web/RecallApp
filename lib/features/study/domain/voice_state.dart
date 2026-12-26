import 'voice_command.dart';
import 'voice_language.dart';

/// Playback state for Text-to-Speech.
enum TtsStatus {
  idle,
  speaking,
  paused,
  unavailable,
  error,
}

/// Recognition state for Speech-to-Text.
enum SttStatus {
  idle,
  listening,
  permissionDenied,
  unavailable,
  error,
}

/// Immutable state snapshot for the Study Session Voice Assistant.
class VoiceAssistantState {
  const VoiceAssistantState({
    this.isEnabled = true,
    this.language = VoiceLanguage.english,
    this.ttsStatus = TtsStatus.idle,
    this.sttStatus = SttStatus.idle,
    this.isTtsAvailable = true,
    this.isSttAvailable = true,
    this.isSelectedLanguageAvailable = true,
    this.recognizedText = '',
    this.lastCommand,
    this.statusMessage,
  });

  final bool isEnabled;
  final VoiceLanguage language;
  final TtsStatus ttsStatus;
  final SttStatus sttStatus;
  final bool isTtsAvailable;
  final bool isSttAvailable;
  final bool isSelectedLanguageAvailable;
  final String recognizedText;
  final VoiceCommand? lastCommand;
  final String? statusMessage;

  bool get isSpeaking => ttsStatus == TtsStatus.speaking;
  bool get isPaused => ttsStatus == TtsStatus.paused;
  bool get isListening => sttStatus == SttStatus.listening;

  VoiceAssistantState copyWith({
    bool? isEnabled,
    VoiceLanguage? language,
    TtsStatus? ttsStatus,
    SttStatus? sttStatus,
    bool? isTtsAvailable,
    bool? isSttAvailable,
    bool? isSelectedLanguageAvailable,
    String? recognizedText,
    VoiceCommand? lastCommand,
    bool clearLastCommand = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return VoiceAssistantState(
      isEnabled: isEnabled ?? this.isEnabled,
      language: language ?? this.language,
      ttsStatus: ttsStatus ?? this.ttsStatus,
      sttStatus: sttStatus ?? this.sttStatus,
      isTtsAvailable: isTtsAvailable ?? this.isTtsAvailable,
      isSttAvailable: isSttAvailable ?? this.isSttAvailable,
      isSelectedLanguageAvailable:
          isSelectedLanguageAvailable ?? this.isSelectedLanguageAvailable,
      recognizedText: recognizedText ?? this.recognizedText,
      lastCommand: clearLastCommand ? null : (lastCommand ?? this.lastCommand),
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }
}
