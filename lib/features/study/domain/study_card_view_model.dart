import '../../cards/domain/study_card.dart';

/// Minimal view model passed to `StudyFlashcardView` so presentation widgets
/// do not depend on scheduling internals.
class StudyCardContent {
  const StudyCardContent({
    required this.cardId,
    required this.question,
    required this.answer,
  });

  factory StudyCardContent.fromCard(StudyCard card) {
    return StudyCardContent(
      cardId: card.id,
      question: card.question,
      answer: card.answer,
    );
  }

  final int cardId;
  final String question;
  final String answer;
}
