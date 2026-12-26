import 'package:flutter_tts/flutter_tts.dart';

import '../domain/voice_language.dart';
import '../domain/voice_state.dart';

/// Abstraction over platform Text-to-Speech so tests can substitute a fake.
abstract interface class TtsService {
  void setStatusListener(void Function(TtsStatus status, String? message)? listener);

  Future<bool> initialize();

  Future<bool> isLanguageAvailable(VoiceLanguage language);

  Future<bool> setLanguage(VoiceLanguage language);

  Future<void> speak(String text);

  Future<void> pause();

  Future<void> stop();

  Future<void> dispose();
}

/// Real `flutter_tts`-backed implementation with graceful error fallbacks.
class FlutterTtsService implements TtsService {
  FlutterTtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;
  void Function(TtsStatus status, String? message)? _listener;

  @override
  void setStatusListener(
    void Function(TtsStatus status, String? message)? listener,
  ) {
    _listener = listener;
  }

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      _tts.setStartHandler(() {
        _listener?.call(TtsStatus.speaking, null);
      });
      _tts.setCompletionHandler(() {
        _listener?.call(TtsStatus.idle, null);
      });
      _tts.setCancelHandler(() {
        _listener?.call(TtsStatus.idle, null);
      });
      _tts.setPauseHandler(() {
        _listener?.call(TtsStatus.paused, null);
      });
      _tts.setContinueHandler(() {
        _listener?.call(TtsStatus.speaking, null);
      });
      _tts.setErrorHandler((msg) {
        _listener?.call(
          TtsStatus.error,
          msg?.toString().isNotEmpty == true
              ? 'Speech playback error.'
              : 'Unable to play speech.',
        );
      });

      _initialized = true;
      return true;
    } catch (_) {
      _listener?.call(
        TtsStatus.unavailable,
        'Text-to-speech is not available on this device.',
      );
      return false;
    }
  }

  @override
  Future<bool> isLanguageAvailable(VoiceLanguage language) async {
    try {
      await initialize();
      final result = await _tts.isLanguageAvailable(language.localeId);
      if (result is bool) return result;
      if (result is num) return result > 0;
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> setLanguage(VoiceLanguage language) async {
    try {
      await initialize();
      final available = await isLanguageAvailable(language);
      if (!available) return false;
      final res = await _tts.setLanguage(language.localeId);
      if (res is num) return res == 1;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      await initialize();
      // Always stop any previous speech to avoid overlapping audio.
      await _tts.stop();
      _listener?.call(TtsStatus.speaking, null);
      await _tts.speak(trimmed);
    } catch (_) {
      _listener?.call(
        TtsStatus.error,
        'Unable to read text aloud on this device.',
      );
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _tts.pause();
    } catch (_) {
      // Pause may be unsupported on some platforms; keep state safe.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
      _listener?.call(TtsStatus.idle, null);
    } catch (_) {
      _listener?.call(TtsStatus.idle, null);
    }
  }

  @override
  Future<void> dispose() async {
    _listener = null;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore disposal errors on unavailable platforms.
    }
  }
}
