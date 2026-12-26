import 'package:drift/drift.dart';

/// Stores flashcard decks created by the user.
@DataClassName('DeckRow')
@TableIndex(name: 'idx_decks_name', columns: {#name})
class Decks extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().check(
    // ignore: recursive_getters
    name.trim().length.isBiggerThanValue(0),
  )();

  TextColumn get description => text().withDefault(const Constant(''))();

  /// ARGB color integer (e.g., `0xFF17B8A6`).
  IntColumn get color => integer().withDefault(const Constant(0xFF17B8A6))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
