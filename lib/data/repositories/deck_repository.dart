import '../../core/database/database_helper.dart';
import '../models/models.dart';

class DeckRepository {
  final DatabaseHelper _dbHelper;
  DeckRepository(this._dbHelper);

  Future<List<Deck>> getAllDecks() async {
    final db = await _dbHelper.database;
    final today = DateTime.now();
    final todayStr =
        DateTime(today.year, today.month, today.day).toIso8601String();

    final rows = await db.rawQuery('''
      SELECT
        d.*,
        COUNT(DISTINCT c.id) as card_count,
        COUNT(DISTINCT CASE
          WHEN s.next_review_date IS NULL OR s.next_review_date <= ?
          THEN c.id
        END) as due_count,
        COUNT(DISTINCT CASE
          WHEN s.next_review_date IS NOT NULL
          THEN c.id
        END) as mastered_count
      FROM decks d
      LEFT JOIN cards c ON c.deck_id = d.id
      LEFT JOIN srs_data s ON s.card_id = c.id
      GROUP BY d.id
      ORDER BY d.sort_order ASC, d.created_at DESC
    ''', [todayStr]);

    return rows.map((r) => Deck.fromMap(r)).toList();
  }

  Future<Deck> insertDeck(Deck deck) async {
    final db = await _dbHelper.database;
    final id = await db.insert('decks', deck.toMap());
    return deck.copyWith(id: id);
  }

  Future<void> updateDeck(Deck deck) async {
    final db = await _dbHelper.database;
    await db.update('decks', deck.toMap(), where: 'id = ?', whereArgs: [deck.id]);
  }

  Future<void> deleteDeck(int id) async {
    final db = await _dbHelper.database;
    await db.delete('decks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateSortOrder(List<int> deckIds) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    for (int i = 0; i < deckIds.length; i++) {
      batch.update('decks', {'sort_order': i}, where: 'id = ?', whereArgs: [deckIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  Future<Deck?> getDeckById(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.query('decks', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Deck.fromMap(rows.first);
  }
}
