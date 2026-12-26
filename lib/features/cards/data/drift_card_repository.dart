import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/cards_dao.dart';
import '../../../core/database/database_exception.dart';
import '../domain/card_repository.dart';
import '../domain/card_state.dart';
import '../domain/card_validator.dart';
import '../domain/study_card.dart';
import 'card_mapper.dart';

/// Drift SQLite implementation of [CardRepository].
class DriftCardRepository implements CardRepository {
  DriftCardRepository(this._dao);

  final CardsDao _dao;

  @override
  Future<StudyCard> createCard({
    required int deckId,
    required String question,
    required String answer,
    DateTime? dueDate,
    double stability = 0.0,
    double difficulty = 0.0,
    int reps = 0,
    int lapses = 0,
    CardState state = CardState.newCard,
  }) {
    final trimmedQuestion = CardValidator.normalizeContent(question);
    final trimmedAnswer = CardValidator.normalizeContent(answer);
    if (trimmedQuestion.isEmpty) {
      throw const DatabaseOperationException('Card question cannot be empty.');
    }
    if (trimmedAnswer.isEmpty) {
      throw const DatabaseOperationException('Card answer cannot be empty.');
    }

    return runDatabaseOperation('Failed to create card.', () async {
      final now = DateTime.now();
      final id = await _dao.insertCard(
        CardsCompanion.insert(
          deckId: deckId,
          question: trimmedQuestion,
          answer: trimmedAnswer,
          createdAt: Value(now),
          updatedAt: Value(now),
          dueDate: Value(dueDate ?? now),
          stability: Value(stability),
          difficulty: Value(difficulty),
          reps: Value(reps),
          lapses: Value(lapses),
          state: Value(state.value),
        ),
      );
      final created = await _dao.getCardById(id);
      if (created == null) {
        throw const DatabaseOperationException(
          'Created card could not be reloaded.',
        );
      }
      return created.toDomain();
    });
  }

  @override
  Future<List<StudyCard>> getCardsByDeck(int deckId) {
    return runDatabaseOperation(
      'Failed to load cards for deck #$deckId.',
      () async {
        final rows = await _dao.getCardsByDeck(deckId);
        return rows.map((row) => row.toDomain()).toList(growable: false);
      },
    );
  }

  @override
  Stream<List<StudyCard>> watchCardsByDeck(int deckId) {
    return _dao
        .watchCardsByDeck(deckId)
        .map((rows) => rows.map((row) => row.toDomain()).toList(growable: false));
  }

  @override
  Future<StudyCard?> getCardById(int id) {
    return runDatabaseOperation('Failed to load card #$id.', () async {
      final row = await _dao.getCardById(id);
      return row?.toDomain();
    });
  }

  @override
  Stream<StudyCard?> watchCardById(int id) {
    return _dao.watchCardById(id).map((row) => row?.toDomain());
  }

  @override
  Future<StudyCard> updateCard(StudyCard card) {
    final trimmedQuestion = CardValidator.normalizeContent(card.question);
    final trimmedAnswer = CardValidator.normalizeContent(card.answer);
    if (trimmedQuestion.isEmpty) {
      throw const DatabaseOperationException('Card question cannot be empty.');
    }
    if (trimmedAnswer.isEmpty) {
      throw const DatabaseOperationException('Card answer cannot be empty.');
    }

    return runDatabaseOperation('Failed to update card #${card.id}.', () async {
      final now = DateTime.now();
      final updatedRows = await _dao.updateCardRow(
        card.id,
        CardsCompanion(
          deckId: Value(card.deckId),
          question: Value(trimmedQuestion),
          answer: Value(trimmedAnswer),
          updatedAt: Value(now),
          dueDate: Value(card.dueDate),
          stability: Value(card.stability),
          difficulty: Value(card.difficulty),
          reps: Value(card.reps),
          lapses: Value(card.lapses),
          state: Value(card.state.value),
        ),
      );
      if (updatedRows == 0) {
        throw DatabaseOperationException('Card #${card.id} was not found.');
      }
      final reloaded = await _dao.getCardById(card.id);
      if (reloaded == null) {
        throw DatabaseOperationException(
          'Updated card #${card.id} could not be reloaded.',
        );
      }
      return reloaded.toDomain();
    });
  }

  @override
  Future<StudyCard> updateCardContent({
    required int id,
    required String question,
    required String answer,
  }) {
    final trimmedQuestion = CardValidator.normalizeContent(question);
    final trimmedAnswer = CardValidator.normalizeContent(answer);
    if (trimmedQuestion.isEmpty) {
      throw const DatabaseOperationException('Card question cannot be empty.');
    }
    if (trimmedAnswer.isEmpty) {
      throw const DatabaseOperationException('Card answer cannot be empty.');
    }

    return runDatabaseOperation('Failed to update card #$id.', () async {
      final now = DateTime.now();
      final updatedRows = await _dao.updateCardRow(
        id,
        CardsCompanion(
          question: Value(trimmedQuestion),
          answer: Value(trimmedAnswer),
          updatedAt: Value(now),
        ),
      );
      if (updatedRows == 0) {
        throw DatabaseOperationException('Card #$id was not found.');
      }
      final reloaded = await _dao.getCardById(id);
      if (reloaded == null) {
        throw DatabaseOperationException(
          'Updated card #$id could not be reloaded.',
        );
      }
      return reloaded.toDomain();
    });
  }

  @override
  Future<bool> deleteCard(int id) {
    return runDatabaseOperation('Failed to delete card #$id.', () async {
      final deletedRows = await _dao.deleteCardById(id);
      return deletedRows > 0;
    });
  }

  @override
  Future<List<StudyCard>> getDueCards({
    DateTime? asOf,
    int? deckId,
    int? limit,
  }) {
    return runDatabaseOperation('Failed to load due cards.', () async {
      final rows = await _dao.getDueCards(
        asOf: asOf ?? DateTime.now(),
        deckId: deckId,
        limit: limit,
      );
      return rows.map((row) => row.toDomain()).toList(growable: false);
    });
  }

  @override
  Stream<List<StudyCard>> watchDueCards({
    DateTime? asOf,
    int? deckId,
    int? limit,
  }) {
    return _dao
        .watchDueCards(
          asOf: asOf ?? DateTime.now(),
          deckId: deckId,
          limit: limit,
        )
        .map((rows) => rows.map((row) => row.toDomain()).toList(growable: false));
  }
}
