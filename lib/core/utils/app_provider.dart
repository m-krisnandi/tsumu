import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../core/database/database_helper.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late final DeckRepository _deckRepo;
  late final CardRepository _cardRepo;
  late final SrsRepository _srsRepo;
  late final StatisticsRepository _statsRepo;

  List<Deck> _decks = [];
  bool _isLoading = false;
  bool _isDarkTheme = true;

  List<Deck> get decks => _decks;
  bool get isLoading => _isLoading;
  bool get isDarkTheme => _isDarkTheme;

  AppProvider() {
    _deckRepo = DeckRepository(_dbHelper);
    _cardRepo = CardRepository(_dbHelper);
    _srsRepo = SrsRepository(_dbHelper);
    _statsRepo = StatisticsRepository(_dbHelper);
    _loadThemePref();
  }

  DeckRepository get deckRepo => _deckRepo;
  CardRepository get cardRepo => _cardRepo;
  SrsRepository get srsRepo => _srsRepo;
  StatisticsRepository get statsRepo => _statsRepo;

  Future<void> _loadThemePref() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkTheme = prefs.getBool('isDarkTheme') ?? true;
    notifyListeners();
  }

  void toggleTheme() async {
    _isDarkTheme = !_isDarkTheme;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkTheme', _isDarkTheme);
  }

  Future<void> loadDecks() async {
    _isLoading = true;
    notifyListeners();
    try {
      _decks = await _deckRepo.getAllDecks();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Deck> createDeck(String name, String icon, String color) async {
    final deck = Deck(name: name, icon: icon, color: color);
    final created = await _deckRepo.insertDeck(deck);
    await loadDecks();
    return created;
  }

  Future<void> updateDeck(Deck deck) async {
    final old = _decks.where((d) => d.id == deck.id).firstOrNull;
    if (old != null && old.icon.startsWith('/') && old.icon != deck.icon) {
      try {
        final f = File(old.icon);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    await _deckRepo.updateDeck(deck);
    await loadDecks();
  }

  Future<void> reorderDecks(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final deck = _decks.removeAt(oldIndex);
    _decks.insert(newIndex, deck);
    notifyListeners();
    await _deckRepo.updateSortOrder(_decks.map((d) => d.id!).toList());
  }

  Future<void> deleteDeck(int id) async {
    final deck = _decks.where((d) => d.id == id).firstOrNull;
    if (deck != null && deck.icon.startsWith('/')) {
      try {
        final f = File(deck.icon);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    await _deckRepo.deleteDeck(id);
    await loadDecks();
  }

  Future<void> resetDeckProgress(int deckId) async {
    await _srsRepo.resetDeckProgress(deckId);
    await loadDecks();
  }

  DatabaseHelper get dbHelper => _dbHelper;

  Future<String> backupDatabase(String destPath) async {
    final dbPath = await _dbHelper.getDbPath();
    await _dbHelper.close();
    await File(dbPath).copy(destPath);
    await _dbHelper.reopen();
    return destPath;
  }

  Future<void> restoreDatabase(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!sourceFile.existsSync()) throw Exception('File not found');
    final header = await sourceFile.openRead(0, 16).first;
    if (header.length < 16 ||
        String.fromCharCodes(header.sublist(0, 6)) != 'SQLite') {
      throw Exception('Not a valid database file');
    }
    final dbPath = await _dbHelper.getDbPath();
    await _dbHelper.close();
    await sourceFile.copy(dbPath);
    await _dbHelper.reopen();
    await loadDecks();
  }
}
