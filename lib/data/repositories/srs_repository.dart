import '../../core/database/database_helper.dart';
import '../../core/utils/srs_algorithm.dart';
import '../models/models.dart';

class SrsRepository {
  final DatabaseHelper _dbHelper;
  SrsRepository(this._dbHelper);

  Future<SrsData?> getSrsDataByCard(int cardId) async {
    final db = await _dbHelper.database;
    final rows =
        await db.query('srs_data', where: 'card_id = ?', whereArgs: [cardId]);
    if (rows.isEmpty) return null;
    return SrsData.fromMap(rows.first);
  }

  Future<void> updateSrsData(SrsData data) async {
    final db = await _dbHelper.database;
    await db.update('srs_data', data.toMap(),
        where: 'card_id = ?', whereArgs: [data.cardId]);
  }

  Future<void> applyRating(int cardId, int deckId, SrsRating rating) async {
    var data = await getSrsDataByCard(cardId);
    data ??= SrsData(cardId: cardId);
    final updated = SrsAlgorithm.applyRating(data, rating);

    final db = await _dbHelper.database;
    final existing =
        await db.query('srs_data', where: 'card_id = ?', whereArgs: [cardId]);
    if (existing.isEmpty) {
      await db.insert('srs_data', updated.toMap());
    } else {
      await db.update('srs_data', updated.toMap(),
          where: 'card_id = ?', whereArgs: [cardId]);
    }

    await db.insert('study_log', {
      'card_id': cardId,
      'deck_id': deckId,
      'rating': rating.name,
      'studied_at': DateTime.now().toIso8601String(),
    });
  }

  /// Reset all SRS progress for a deck — sets cards back to initial state.
  Future<void> resetDeckProgress(int deckId) async {
    final db = await _dbHelper.database;
    await db.rawUpdate('''
      UPDATE srs_data SET
        easiness_factor = 2.5,
        interval_days = 0,
        repetitions = 0,
        next_review_date = NULL
      WHERE card_id IN (SELECT id FROM cards WHERE deck_id = ?)
    ''', [deckId]);
    await db.delete('study_log', where: 'deck_id = ?', whereArgs: [deckId]);
  }
}
