import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class StatisticsRepository {
  final DatabaseHelper _dbHelper;
  StatisticsRepository(this._dbHelper);

  Future<Map<String, dynamic>> getOverallStats() async {
    final db = await _dbHelper.database;

    final totalCards = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM cards'),
        ) ??
        0;

    final totalDecks = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM decks'),
        ) ??
        0;

    final reviewed = Sqflite.firstIntValue(
          await db.rawQuery(
              'SELECT COUNT(*) FROM srs_data WHERE repetitions > 0'),
        ) ??
        0;

    final accuracy =
        totalCards > 0 ? (reviewed / totalCards * 100).round() : 0;

    return {
      'total_decks': totalDecks,
      'total_cards': totalCards,
      'total_reviewed': reviewed,
      'accuracy': accuracy,
    };
  }

  /// Returns activity data for the given period.
  /// [isWeekly]: true = 7-day week view, false = weekly-grouped month view
  /// [offset]: 0 = current period, -1 = previous, etc.
  Future<List<Map<String, dynamic>>> getActivityData({
    required bool isWeekly,
    required int offset,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (isWeekly) {
      return _getWeeklyData(db, today, offset);
    } else {
      return _getMonthlyData(db, now, offset);
    }
  }

  Future<List<Map<String, dynamic>>> _getWeeklyData(
    Database db,
    DateTime today,
    int offset,
  ) async {
    final daysFromMonday = today.weekday - 1;
    final startOfCurrentWeek = today.subtract(Duration(days: daysFromMonday));
    final startOfWeek = startOfCurrentWeek.add(Duration(days: offset * 7));

    final results = <Map<String, dynamic>>[];
    for (int i = 0; i < 7; i++) {
      final day = startOfWeek.add(Duration(days: i));
      final dayStr = _formatDate(day);
      final count = Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(*) FROM study_log WHERE date(studied_at) = ?',
              [dayStr],
            ),
          ) ??
          0;
      results.add({'date': day, 'count': count});
    }
    return results;
  }

  Future<List<Map<String, dynamic>>> _getMonthlyData(
    Database db,
    DateTime now,
    int offset,
  ) async {
    final targetDate = DateTime(now.year, now.month + offset, 1);
    final daysInMonth =
        DateUtils.getDaysInMonth(targetDate.year, targetDate.month);

    final results = <Map<String, dynamic>>[];
    int weekNum = 1;
    int dayNum = 1;
    while (dayNum <= daysInMonth) {
      final weekStart = DateTime(targetDate.year, targetDate.month, dayNum);
      final weekEndDay = min(dayNum + 6, daysInMonth);
      final weekEnd = DateTime(targetDate.year, targetDate.month, weekEndDay);

      final count = Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(*) FROM study_log WHERE date(studied_at) BETWEEN ? AND ?',
              [_formatDate(weekStart), _formatDate(weekEnd)],
            ),
          ) ??
          0;

      results.add({
        'date': weekStart,
        'count': count,
        'week': weekNum,
        'weekEnd': weekEnd,
      });
      weekNum++;
      dayNum += 7;
    }
    return results;
  }

  Future<int> getFavoriteCount() async {
    final db = await _dbHelper.database;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM cards WHERE is_favorite = 1'),
        ) ?? 0;
  }

  Future<Map<String, int>> getDeckStats(int deckId) async {
    final db = await _dbHelper.database;
    final today = DateTime.now();
    final todayStr =
        DateTime(today.year, today.month, today.day).toIso8601String();

    final total = Sqflite.firstIntValue(
          await db.rawQuery(
              'SELECT COUNT(*) FROM cards WHERE deck_id = ?', [deckId]),
        ) ??
        0;

    final due = Sqflite.firstIntValue(
          await db.rawQuery('''
        SELECT COUNT(*) FROM cards c
        LEFT JOIN srs_data s ON s.card_id = c.id
        WHERE c.deck_id = ?
          AND (s.id IS NULL OR s.next_review_date IS NULL OR s.next_review_date <= ?)
      ''', [deckId, todayStr]),
        ) ??
        0;

    return {'total': total, 'due': due};
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
