import '../../../core/database/app_database.dart';
import '../domain/card_state.dart';
import '../domain/study_card.dart';

extension CardRowMapper on CardRow {
  StudyCard toDomain() {
    return StudyCard(
      id: id,
      deckId: deckId,
      question: question,
      answer: answer,
      createdAt: createdAt,
      updatedAt: updatedAt,
      dueDate: dueDate,
      stability: stability,
      difficulty: difficulty,
      reps: reps,
      lapses: lapses,
      state: CardState.fromValue(state),
    );
  }
}
