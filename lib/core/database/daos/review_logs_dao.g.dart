// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$ReviewLogsDaoMixin on DatabaseAccessor<AppDatabase> {
  $DecksTable get decks => attachedDatabase.decks;
  $CardsTable get cards => attachedDatabase.cards;
  $ReviewLogsTable get reviewLogs => attachedDatabase.reviewLogs;
  ReviewLogsDaoManager get managers => ReviewLogsDaoManager(this);
}

class ReviewLogsDaoManager {
  final _$ReviewLogsDaoMixin _db;
  ReviewLogsDaoManager(this._db);
  $$DecksTableTableManager get decks =>
      $$DecksTableTableManager(_db.attachedDatabase, _db.decks);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db.attachedDatabase, _db.cards);
  $$ReviewLogsTableTableManager get reviewLogs =>
      $$ReviewLogsTableTableManager(_db.attachedDatabase, _db.reviewLogs);
}
