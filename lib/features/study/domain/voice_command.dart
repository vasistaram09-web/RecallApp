/// Recognized hands-free study commands.
///
/// Intentionally excludes FSRS rating commands so ratings are always chosen
/// explicitly by the learner.
enum VoiceCommand {
  repeatQuestion('Repeat question'),
  showAnswer('Show answer'),
  repeatAnswer('Repeat answer'),
  nextCard('Next card'),
  stopSpeaking('Stop speaking'),
  startListening('Start listening');

  const VoiceCommand(this.label);

  final String label;
}

/// Parses a speech transcript into a [VoiceCommand], or returns `null` when
/// the transcript is not a recognized command.
///
/// Rating words (e.g. "again", "hard", "good", "easy") are intentionally
/// ignored so voice recognition can never submit an FSRS rating automatically.
VoiceCommand? parseVoiceCommand(String transcript) {
  final normalized = transcript
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s\u0B80-\u0BFF]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  if (normalized.isEmpty) return null;

  return switch (normalized) {
    'repeat question' ||
    'read question' ||
    'question again' ||
    'கேள்வியை மீண்டும்' =>
      VoiceCommand.repeatQuestion,
    'show answer' ||
    'reveal answer' ||
    'answer' ||
    'பதிலை காட்டு' =>
      VoiceCommand.showAnswer,
    'repeat answer' ||
    'read answer' ||
    'answer again' ||
    'பதிலை மீண்டும்' =>
      VoiceCommand.repeatAnswer,
    'next card' ||
    'next' ||
    'அடுத்த அட்டை' =>
      VoiceCommand.nextCard,
    'stop speaking' ||
    'stop reading' ||
    'stop' ||
    'quiet' ||
    'நிறுத்து' =>
      VoiceCommand.stopSpeaking,
    'start listening' ||
    'listen' ||
    'கேள்' =>
      VoiceCommand.startListening,
    _ => null,
  };
}
