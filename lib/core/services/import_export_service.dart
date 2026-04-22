import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/models/models.dart';

class ImportExportService {
  /// Parse a CSV file (bytes) and return list of FlashCards for [deckId].
  /// Each row: front, back (first two columns, comma or semicolon separated)
  static List<FlashCard> parseCsvBytes(int deckId, Uint8List bytes) {
    final csvString = utf8.decode(bytes);
    final rows = const CsvToListConverter(eol: '\n').convert(csvString);
    final cards = <FlashCard>[];
    for (final row in rows) {
      if (row.length >= 2) {
        final front = row[0].toString().trim();
        final back = row[1].toString().trim();
        if (front.isNotEmpty && back.isNotEmpty) {
          cards.add(FlashCard(deckId: deckId, frontText: front, backText: back));
        }
      }
    }
    return cards;
  }

  /// Parse an Excel (.xlsx) file and return list of FlashCards for [deckId].
  /// Uses first sheet, first two columns as front/back. Skips empty rows.
  static List<FlashCard> parseExcelBytes(int deckId, Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    final sheetName = excel.tables.keys.first;
    final sheet = excel.tables[sheetName]!;
    final cards = <FlashCard>[];
    for (final row in sheet.rows) {
      if (row.length < 2) continue;
      final front = row[0]?.value?.toString().trim() ?? '';
      final back = row[1]?.value?.toString().trim() ?? '';
      if (front.isNotEmpty && back.isNotEmpty) {
        cards.add(FlashCard(deckId: deckId, frontText: front, backText: back));
      }
    }
    return cards;
  }

  static Future<String?> exportToCsv(Deck deck, List<FlashCard> cards) async {
    final rows = <List<dynamic>>[
      ['Front', 'Back'],
      ...cards.map((c) => [c.frontText, c.backText]),
    ];
    final csvString = const ListToCsvConverter().convert(rows);
    final bytes = Uint8List.fromList(utf8.encode(csvString));
    final safeName = deck.name.replaceAll(RegExp(r'[^\w\s-]'), '_');
    return FilePicker.platform.saveFile(
      dialogTitle: 'Export CSV',
      fileName: '${safeName}_export.csv',
      bytes: bytes,
    );
  }

  static Future<String?> exportToExcel(Deck deck, List<FlashCard> cards) async {
    final excel = Excel.createExcel();
    final sheet = excel['Flashcards'];
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).value =
        TextCellValue('Front');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 0)).value =
        TextCellValue('Back');
    for (var col = 0; col < 2; col++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = CellStyle(bold: true);
    }

    for (var i = 0; i < cards.length; i++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: i + 1))
          .value = TextCellValue(cards[i].frontText);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: i + 1))
          .value = TextCellValue(cards[i].backText);
    }

    final bytes = excel.encode();
    if (bytes == null) return null;
    final safeName = deck.name.replaceAll(RegExp(r'[^\w\s-]'), '_');
    return FilePicker.platform.saveFile(
      dialogTitle: 'Export Excel',
      fileName: '${safeName}_export.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }

  // ── Templates ──

  static const _sampleRows = [
    ['Front', 'Back'],
    ['Capital of France', 'Paris'],
    ['Hello in Spanish', 'Hola'],
    ['2 + 2', '4'],
    ['Largest planet', 'Jupiter'],
  ];

  /// Generate a CSV template and let the user pick where to save it.
  /// Returns the saved path, or null if cancelled.
  static Future<String?> downloadCsvTemplate() async {
    final csvString = const ListToCsvConverter().convert(_sampleRows);
    final bytes = Uint8List.fromList(utf8.encode(csvString));
    return FilePicker.platform.saveFile(
      dialogTitle: 'Save CSV Template',
      fileName: 'flashcard_template.csv',
      bytes: bytes,
    );
  }

  /// Generate an Excel (.xlsx) template and let the user pick where to save it.
  /// Returns the saved path, or null if cancelled.
  static Future<String?> downloadExcelTemplate() async {
    final excel = Excel.createExcel();
    final sheet = excel['Flashcards'];
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }
    for (var i = 0; i < _sampleRows.length; i++) {
      final row = _sampleRows[i];
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: i)).value =
          TextCellValue(row[0].toString());
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: i)).value =
          TextCellValue(row[1].toString());
    }
    for (var col = 0; col < 2; col++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = CellStyle(bold: true);
    }
    final bytes = excel.encode();
    if (bytes == null) return null;
    return FilePicker.platform.saveFile(
      dialogTitle: 'Save Excel Template',
      fileName: 'flashcard_template.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }
}
