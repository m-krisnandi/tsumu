import '../../core/database/database_helper.dart';
import '../models/models.dart';

class CardRepository {
  final DatabaseHelper _dbHelper;
  CardRepository(this._dbHelper);

  Future<List<FlashCard>> getCardsByDeck(int deckId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'cards',
      where: 'deck_id = ?',
      whereArgs: [deckId],
      orderBy: 'created_at ASC',
    );
    return rows.map((r) => FlashCard.fromMap(r)).toList();
  }

  Future<List<FlashCard>> getDueCardsByDeck(int deckId) async {
    final db = await _dbHelper.database;
    final today = DateTime.now();
    final todayStr =
        DateTime(today.year, today.month, today.day).toIso8601String();

    final rows = await db.rawQuery('''
      SELECT c.*
      FROM cards c
      LEFT JOIN srs_data s ON s.card_id = c.id
      WHERE c.deck_id = ?
        AND (s.id IS NULL OR s.next_review_date IS NULL OR s.next_review_date <= ?)
      ORDER BY RANDOM()
    ''', [deckId, todayStr]);
    return rows.map((r) => FlashCard.fromMap(r)).toList();
  }

  Future<FlashCard> insertCard(FlashCard card) async {
    final db = await _dbHelper.database;
    final id = await db.insert('cards', card.toMap());
    await db.insert('srs_data', SrsData(cardId: id).toMap());
    return card.copyWith(id: id);
  }

  Future<List<FlashCard>> insertCards(List<FlashCard> cards) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    for (final card in cards) {
      batch.insert('cards', card.toMap());
    }
    final ids = await batch.commit();

    final srsBatch = db.batch();
    for (final id in ids) {
      srsBatch.insert('srs_data', SrsData(cardId: id as int).toMap());
    }
    await srsBatch.commit();

    return List.generate(
      cards.length,
      (i) => cards[i].copyWith(id: ids[i] as int),
    );
  }

  Future<void> updateCard(FlashCard card) async {
    final db = await _dbHelper.database;
    await db.update('cards', card.toMap(), where: 'id = ?', whereArgs: [card.id]);
  }

  Future<void> deleteCard(int id) async {
    final db = await _dbHelper.database;
    await db.delete('cards', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCards(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _dbHelper.database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.delete('cards', where: 'id IN ($placeholders)', whereArgs: ids);
  }

  Future<void> toggleFavorite(int cardId) async {
    final db = await _dbHelper.database;
    await db.rawUpdate(
      'UPDATE cards SET is_favorite = CASE WHEN is_favorite = 1 THEN 0 ELSE 1 END WHERE id = ?',
      [cardId],
    );
  }

  Future<List<FlashCard>> getAllFavorites() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'cards',
      where: 'is_favorite = 1',
      orderBy: 'created_at DESC',
    );
    return rows.map((r) => FlashCard.fromMap(r)).toList();
  }
}
