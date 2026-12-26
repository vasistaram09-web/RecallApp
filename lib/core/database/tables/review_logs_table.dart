import 'package:drift/drift.dart';

import 'cards_table.dart';

/// Append-only history of every review performed on a card.
@DataClassName('ReviewLogRow')
@TableIndex(name: 'idx_review_logs_card_id', columns: {#cardId})
@TableIndex(name: 'idx_review_logs_reviewed_at', columns: {#reviewedAt})
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get cardId => integer().references(
    Cards,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();

  /// Review rating: `1=Again`, `2=Hard`, `3=Good`, `4=Easy`.
  IntColumn get rating => integer().check(
    // ignore: recursive_getters
    rating.isBetweenValues(1, 4),
  )();

  DateTimeColumn get reviewedAt => dateTime().withDefault(currentDateAndTime)();

  IntColumn get elapsedDays => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        elapsedDays.isBiggerOrEqualValue(0),
      )();

  IntColumn get scheduledDays => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        scheduledDays.isBiggerOrEqualValue(0),
      )();
}
