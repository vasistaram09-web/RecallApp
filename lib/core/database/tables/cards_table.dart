import 'package:drift/drift.dart';

import 'decks_table.dart';

/// Stores individual flashcards and their scheduling metadata.
///
/// FSRS algorithm logic is intentionally excluded from Module 2; columns
/// such as [stability], [difficulty], [reps], [lapses], [state], and [dueDate]
/// prepare the schema for Module 3.
@DataClassName('CardRow')
@TableIndex(name: 'idx_cards_deck_id', columns: {#deckId})
@TableIndex(name: 'idx_cards_due_date', columns: {#dueDate})
@TableIndex(name: 'idx_cards_deck_due', columns: {#deckId, #dueDate})
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get deckId => integer().references(
    Decks,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();

  TextColumn get question => text().check(
    // ignore: recursive_getters
    question.trim().length.isBiggerThanValue(0),
  )();

  TextColumn get answer => text().check(
    // ignore: recursive_getters
    answer.trim().length.isBiggerThanValue(0),
  )();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get dueDate => dateTime().withDefault(currentDateAndTime)();

  RealColumn get stability => real()
      .withDefault(const Constant(0.0))
      .check(
        // ignore: recursive_getters
        stability.isBiggerOrEqualValue(0.0),
      )();

  RealColumn get difficulty => real()
      .withDefault(const Constant(0.0))
      .check(
        // ignore: recursive_getters
        difficulty.isBiggerOrEqualValue(0.0),
      )();

  IntColumn get reps => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        reps.isBiggerOrEqualValue(0),
      )();

  IntColumn get lapses => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        lapses.isBiggerOrEqualValue(0),
      )();

  /// Encoded `CardState` index (`0=new`, `1=learning`, `2=review`, `3=relearning`).
  IntColumn get state => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        state.isBetweenValues(0, 3),
      )();
}
