import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final docDir = await getApplicationDocumentsDirectory();
    final path = join(docDir.path, 'tsumu.db');

    // Auto-migrate from old database filename
    final oldPath = join(docDir.path, 'flashcard_maker.db');
    final oldFile = File(oldPath);
    if (await oldFile.exists() && !await File(path).exists()) {
      await oldFile.rename(path);
    }

    return openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE decks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT '📚',
        color TEXT NOT NULL DEFAULT '#6366F1',
        is_public INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        deck_id INTEGER NOT NULL,
        front_text TEXT NOT NULL,
        back_text TEXT NOT NULL,
        image_path TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (deck_id) REFERENCES decks(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE srs_data (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        card_id INTEGER NOT NULL UNIQUE,
        easiness_factor REAL NOT NULL DEFAULT 2.5,
        interval_days INTEGER NOT NULL DEFAULT 0,
        repetitions INTEGER NOT NULL DEFAULT 0,
        next_review_date TEXT,
        FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE study_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        card_id INTEGER NOT NULL,
        deck_id INTEGER NOT NULL,
        rating TEXT NOT NULL,
        studied_at TEXT NOT NULL,
        FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE,
        FOREIGN KEY (deck_id) REFERENCES decks(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_cards_deck_id ON cards(deck_id)');
    await db.execute('CREATE INDEX idx_srs_next_review ON srs_data(next_review_date)');
    await db.execute('CREATE INDEX idx_study_log_studied_at ON study_log(studied_at)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 4) {
      try {
        await db.execute('ALTER TABLE decks ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0');
      } catch (_) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE cards ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0');
      } catch (_) {}
    }
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE study_log (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          card_id INTEGER NOT NULL,
          deck_id INTEGER NOT NULL,
          rating TEXT NOT NULL,
          studied_at TEXT NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_study_log_studied_at ON study_log(studied_at)');
    }
    if (oldVersion < 5) {
      // Clean orphaned data from before foreign keys were enabled
      await db.execute('DELETE FROM srs_data WHERE card_id NOT IN (SELECT id FROM cards)');
      await db.execute('DELETE FROM cards WHERE deck_id NOT IN (SELECT id FROM decks)');

      // Recreate study_log with proper FK constraints
      await db.execute('''
        CREATE TABLE study_log_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          card_id INTEGER NOT NULL,
          deck_id INTEGER NOT NULL,
          rating TEXT NOT NULL,
          studied_at TEXT NOT NULL,
          FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE,
          FOREIGN KEY (deck_id) REFERENCES decks(id) ON DELETE CASCADE
        )
      ''');
      await db.execute('''
        INSERT INTO study_log_new SELECT * FROM study_log
        WHERE card_id IN (SELECT id FROM cards)
          AND deck_id IN (SELECT id FROM decks)
      ''');
      await db.execute('DROP TABLE study_log');
      await db.execute('ALTER TABLE study_log_new RENAME TO study_log');
      await db.execute('CREATE INDEX idx_study_log_studied_at ON study_log(studied_at)');
    }
  }

  Future<String> getDbPath() async {
    final docDir = await getApplicationDocumentsDirectory();
    return join(docDir.path, 'tsumu.db');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> reopen() async {
    await close();
    _db = await _initDb();
  }
}
