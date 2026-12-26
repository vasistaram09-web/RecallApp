/// Supported voice languages for TTS and speech recognition in FlashFlow.
enum VoiceLanguage {
  english(
    localeId: 'en-US',
    languagePrefix: 'en',
    label: 'English',
    shortLabel: 'EN',
  ),
  tamil(
    localeId: 'ta-IN',
    languagePrefix: 'ta',
    label: 'Tamil',
    shortLabel: 'TA',
  );

  const VoiceLanguage({
    required this.localeId,
    required this.languagePrefix,
    required this.label,
    required this.shortLabel,
  });

  final String localeId;
  final String languagePrefix;
  final String label;
  final String shortLabel;

  static VoiceLanguage fromCode(String? code) {
    final normalized = code?.trim().toLowerCase() ?? '';
    if (normalized == 'ta' || normalized.startsWith('ta-') || normalized == 'tamil') {
      return VoiceLanguage.tamil;
    }
    return VoiceLanguage.english;
  }
}
