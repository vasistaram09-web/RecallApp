import 'package:speech_to_text/speech_to_text.dart';

import '../domain/voice_language.dart';

/// Abstraction over platform Speech-to-Text so tests can substitute a fake.
abstract interface class SttService {
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  });

  Future<bool> hasPermission();

  Future<bool> startListening({
    required VoiceLanguage language,
    required void Function(String recognizedWords, bool isFinal) onResult,
  });

  Future<void> stopListening();

  Future<void> cancel();

  Future<void> dispose();
}

/// Real `speech_to_text`-backed implementation with graceful error fallbacks.
class SpeechToTextService implements SttService {
  SpeechToTextService({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;

  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    if (_initialized) return true;
    try {
      final ok = await _speech.initialize(
        onStatus: onStatus,
        onError: (err) => onError?.call(err.errorMsg),
      );
      _initialized = ok;
      return ok;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    try {
      return await _speech.hasPermission;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> startListening({
    required VoiceLanguage language,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async {
    try {
      if (!_initialized) {
        final ok = await initialize();
        if (!ok) return false;
      }

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: language.localeId.replaceAll('-', '_'),
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 4),
        ),
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {
      // Safe fallback.
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {
      // Safe fallback.
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _speech.cancel();
    } catch (_) {
      // Ignore disposal errors.
    }
  }
}
