import 'card_state.dart';

/// Immutable domain entity representing a flashcard stored in SQLite.
///
/// Named [StudyCard] to avoid colliding with Material UI's `Card` widget.
class StudyCard {
  const StudyCard({
    required this.id,
    required this.deckId,
    required this.question,
    required this.answer,
    required this.createdAt,
    required this.updatedAt,
    required this.dueDate,
    this.stability = 0.0,
    this.difficulty = 0.0,
    this.reps = 0,
    this.lapses = 0,
    this.state = CardState.newCard,
  });

  final int id;
  final int deckId;
  final String question;
  final String answer;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime dueDate;
  final double stability;
  final double difficulty;
  final int reps;
  final int lapses;
  final CardState state;

  StudyCard copyWith({
    int? id,
    int? deckId,
    String? question,
    String? answer,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    double? stability,
    double? difficulty,
    int? reps,
    int? lapses,
    CardState? state,
  }) {
    return StudyCard(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      state: state ?? this.state,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudyCard &&
        other.id == id &&
        other.deckId == deckId &&
        other.question == question &&
        other.answer == answer &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.dueDate == dueDate &&
        other.stability == stability &&
        other.difficulty == difficulty &&
        other.reps == reps &&
        other.lapses == lapses &&
        other.state == state;
  }

  @override
  int get hashCode => Object.hash(
    id,
    deckId,
    question,
    answer,
    createdAt,
    updatedAt,
    dueDate,
    stability,
    difficulty,
    reps,
    lapses,
    state,
  );
}
