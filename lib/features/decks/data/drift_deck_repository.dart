import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/decks_dao.dart';
import '../../../core/database/database_exception.dart';
import '../domain/deck.dart';
import '../domain/deck_repository.dart';
import '../domain/deck_summary.dart';
import '../domain/deck_validator.dart';
import 'deck_mapper.dart';

/// Drift SQLite implementation of [DeckRepository].
class DriftDeckRepository implements DeckRepository {
  DriftDeckRepository(this._dao);

  final DecksDao _dao;

  @override
  Future<Deck> createDeck({
    required String name,
    String description = '',
    int color = 0xFF17B8A6,
  }) {
    final nameError = DeckValidator.validateName(name);
    if (nameError != null) {
      throw DatabaseOperationException(nameError);
    }
    final descriptionError = DeckValidator.validateDescription(description);
    if (descriptionError != null) {
      throw DatabaseOperationException(descriptionError);
    }

    final trimmedName = DeckValidator.normalizeName(name);
    final trimmedDescription = DeckValidator.normalizeDescription(description);

    return runDatabaseOperation('Failed to create deck.', () async {
      final now = DateTime.now();
      final id = await _dao.insertDeck(
        DecksCompanion.insert(
          name: trimmedName,
          description: Value(trimmedDescription),
          color: Value(color),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      final created = await _dao.getDeckById(id);
      if (created == null) {
        throw const DatabaseOperationException(
          'Created deck could not be reloaded.',
        );
      }
      return created.toDomain();
    });
  }

  @override
  Future<List<Deck>> getAllDecks() {
    return runDatabaseOperation('Failed to load decks.', () async {
      final rows = await _dao.getAllDecks();
      return rows.map((row) => row.toDomain()).toList(growable: false);
    });
  }

  @override
  Stream<List<Deck>> watchAllDecks() {
    return _dao.watchAllDecks().map(
      (rows) => rows.map((row) => row.toDomain()).toList(growable: false),
    );
  }

  @override
  Stream<List<DeckSummary>> watchDecksWithStats({DateTime? asOf}) {
    return _dao
        .watchDecksWithStats(asOf: asOf ?? DateTime.now())
        .map((rows) => rows.map((row) => row.toDomain()).toList(growable: false));
  }

  @override
  Future<Deck?> getDeckById(int id) {
    return runDatabaseOperation('Failed to load deck #$id.', () async {
      final row = await _dao.getDeckById(id);
      return row?.toDomain();
    });
  }

  @override
  Stream<DeckSummary?> watchDeckSummaryById(int id, {DateTime? asOf}) {
    return _dao
        .watchDeckWithStatsById(id, asOf: asOf ?? DateTime.now())
        .map((row) => row?.toDomain());
  }

  @override
  Future<Deck> updateDeck(Deck deck) {
    final nameError = DeckValidator.validateName(deck.name);
    if (nameError != null) {
      throw DatabaseOperationException(nameError);
    }
    final descriptionError = DeckValidator.validateDescription(
      deck.description,
    );
    if (descriptionError != null) {
      throw DatabaseOperationException(descriptionError);
    }

    final trimmedName = DeckValidator.normalizeName(deck.name);
    final trimmedDescription = DeckValidator.normalizeDescription(
      deck.description,
    );

    return runDatabaseOperation('Failed to update deck #${deck.id}.', () async {
      final now = DateTime.now();
      final updatedRows = await _dao.updateDeckRow(
        deck.id,
        DecksCompanion(
          name: Value(trimmedName),
          description: Value(trimmedDescription),
          color: Value(deck.color),
          updatedAt: Value(now),
        ),
      );
      if (updatedRows == 0) {
        throw DatabaseOperationException('Deck #${deck.id} was not found.');
      }
      final reloaded = await _dao.getDeckById(deck.id);
      if (reloaded == null) {
        throw DatabaseOperationException(
          'Updated deck #${deck.id} could not be reloaded.',
        );
      }
      return reloaded.toDomain();
    });
  }

  @override
  Future<bool> deleteDeck(int id) {
    return runDatabaseOperation('Failed to delete deck #$id.', () async {
      final deletedRows = await _dao.deleteDeckById(id);
      return deletedRows > 0;
    });
  }
}
