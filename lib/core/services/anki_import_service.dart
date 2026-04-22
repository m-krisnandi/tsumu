import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/models/models.dart';

class _AnkiModel {
  final List<int> frontIndices;
  final List<int> backIndices;
  _AnkiModel({required this.frontIndices, required this.backIndices});
}

class AnkiImportService {
  static const _fieldSeparator = '\x1f';
  static final _htmlTagRegex = RegExp(r'<[^>]*>');
  static final _clozeRegex = RegExp(r'\{\{c\d+::([^}]*?)(?:::.*?)?\}\}');
  static final _fieldRefRegex = RegExp(r'\{\{([^#/}]+?)\}\}');
  static final _numericRegex = RegExp(r'^\d+$');

  static const _targetFiles = ['collection.anki21', 'collection.anki2'];

  static Future<List<FlashCard>> parseApkgFile(int deckId, String path) async {
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final tempDbPath = '${tempDir.path}/anki_import_$timestamp.db';

    try {
      final dbBytes = await _extractDbFromZip(path);
      if (dbBytes == null) {

        return [];
      }

      await File(tempDbPath).writeAsBytes(dbBytes, flush: true);
      return await _extractCards(deckId, tempDbPath);
    } catch (_) {
      return [];
    } finally {
      try {
        final f = File(tempDbPath);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
  }

  static Future<Uint8List?> _extractDbFromZip(String zipPath) async {
    RandomAccessFile? raf;
    try {
      raf = await File(zipPath).open(mode: FileMode.read);
      final fileLength = await raf.length();
      if (fileLength < 22) return null;

      final searchSize = min(fileLength, 65557);
      await raf.setPosition(fileLength - searchSize);
      final searchBytes = await raf.read(searchSize);

      int eocdOffset = -1;
      for (int i = searchBytes.length - 22; i >= 0; i--) {
        if (searchBytes[i] == 0x50 &&
            searchBytes[i + 1] == 0x4b &&
            searchBytes[i + 2] == 0x05 &&
            searchBytes[i + 3] == 0x06) {
          eocdOffset = i;
          break;
        }
      }
      if (eocdOffset == -1) return null;

      final eocd = ByteData.view(
          searchBytes.buffer, searchBytes.offsetInBytes + eocdOffset);
      final cdSize = eocd.getUint32(12, Endian.little);
      final cdOffset = eocd.getUint32(16, Endian.little);

      await raf.setPosition(cdOffset);
      final cdBytes = await raf.read(cdSize);

      int pos = 0;
      while (pos < cdBytes.length - 46) {
        final cd =
            ByteData.view(cdBytes.buffer, cdBytes.offsetInBytes + pos);
        if (cd.getUint32(0, Endian.little) != 0x02014b50) break;

        final compressionMethod = cd.getUint16(10, Endian.little);
        final compressedSize = cd.getUint32(20, Endian.little);
        final nameLength = cd.getUint16(28, Endian.little);
        final extraLength = cd.getUint16(30, Endian.little);
        final commentLength = cd.getUint16(32, Endian.little);
        final localHeaderOffset = cd.getUint32(42, Endian.little);

        final nameBytes = cdBytes.sublist(pos + 46, pos + 46 + nameLength);
        final name = String.fromCharCodes(nameBytes);

        if (_targetFiles.contains(name)) {
          await raf.setPosition(localHeaderOffset);
          final localHeader = await raf.read(30);
          final lh = ByteData.view(
              localHeader.buffer, localHeader.offsetInBytes);
          final lhNameLen = lh.getUint16(26, Endian.little);
          final lhExtraLen = lh.getUint16(28, Endian.little);

          await raf.setPosition(
              localHeaderOffset + 30 + lhNameLen + lhExtraLen);
          final compressedData = await raf.read(compressedSize);

          if (compressionMethod == 0) {
            return Uint8List.fromList(compressedData);
          } else if (compressionMethod == 8) {
            final inflated =
                ZLibCodec(raw: true).decoder.convert(compressedData);
            return Uint8List.fromList(inflated);
          }
          return null;
        }

        pos += 46 + nameLength + extraLength + commentLength;
      }
    } catch (_) {
      // ZIP read failed
    } finally {
      await raf?.close();
    }
    return null;
  }

  /// Parse model templates from the `col` table to determine front/back field mapping.
  static Future<Map<int, _AnkiModel>> _parseModels(Database db) async {
    final models = <int, _AnkiModel>{};
    try {
      final colRows = await db.rawQuery('SELECT models FROM col LIMIT 1');
      if (colRows.isEmpty) return models;

      final modelsJson =
          jsonDecode(colRows.first['models'] as String) as Map<String, dynamic>;

      for (final entry in modelsJson.entries) {
        try {
          final model = entry.value as Map<String, dynamic>;
          final flds = (model['flds'] as List)
              .map((f) => (f as Map<String, dynamic>)['name'] as String)
              .toList();

          final tmpls = model['tmpls'] as List;
          if (tmpls.isEmpty) continue;
          final tmpl = tmpls.first as Map<String, dynamic>;

          final qfmt = tmpl['qfmt'] as String? ?? '';
          final afmt = tmpl['afmt'] as String? ?? '';

          final frontIndices = <int>[];
          for (final m in _fieldRefRegex.allMatches(qfmt)) {
            final name = m.group(1)!.trim();
            final idx = flds.indexOf(name);
            if (idx >= 0) frontIndices.add(idx);
          }

          final frontSet = frontIndices.toSet();
          final backIndices = <int>[];
          for (final m in _fieldRefRegex.allMatches(afmt)) {
            final name = m.group(1)!.trim();
            if (name == 'FrontSide') continue;
            final idx = flds.indexOf(name);
            if (idx >= 0 && !frontSet.contains(idx)) backIndices.add(idx);
          }

          models[int.parse(entry.key)] =
              _AnkiModel(frontIndices: frontIndices, backIndices: backIndices);
        } catch (_) {
          continue;
        }
      }
    } catch (_) {}

    return models;
  }

  static Future<List<FlashCard>> _extractCards(
      int deckId, String dbPath) async {
    Database? db;
    try {
      db = await openDatabase(dbPath, readOnly: true, singleInstance: false);

      final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='notes'");
      if (tables.isEmpty) return [];

      final models = await _parseModels(db);
      final notes = await db.query('notes');
      final cards = <FlashCard>[];

      for (final note in notes) {
        try {
          final flds = (note['flds'] as String?) ?? '';
          final fields = flds.split(_fieldSeparator);
          if (fields.length < 2) continue;

          final mid = note['mid'] as int?;
          final model = mid != null ? models[mid] : null;

          String front;
          String back;

          if (model != null &&
              model.frontIndices.isNotEmpty &&
              model.backIndices.isNotEmpty) {
            front = _buildText(fields, model.frontIndices);
            back = _buildText(fields, model.backIndices);
          } else {
            // Fallback: heuristic — skip numeric-only fields
            final meaningful = <int>[];
            for (int i = 0; i < fields.length; i++) {
              final cleaned = _cleanField(fields[i]);
              if (cleaned.isNotEmpty && !_numericRegex.hasMatch(cleaned)) {
                meaningful.add(i);
              }
            }
            if (meaningful.length < 2) {
              front = _cleanField(fields[0]);
              back = fields.length > 1 ? _cleanField(fields[1]) : '';
            } else {
              front = _cleanField(fields[meaningful[0]]);
              back = meaningful
                  .skip(1)
                  .map((i) => _cleanField(fields[i]))
                  .where((s) => s.isNotEmpty)
                  .join('\n');
            }
          }

          if (front.isEmpty || back.isEmpty) continue;

          cards.add(
              FlashCard(deckId: deckId, frontText: front, backText: back));
        } catch (_) {
          continue;
        }
      }

      return cards;
    } catch (_) {
      return [];
    } finally {
      try {
        await db?.close();
      } catch (_) {}
    }
  }

  /// Build display text from specific field indices, filtering out noise.
  static String _buildText(List<String> fields, List<int> indices) {
    final parts = <String>[];
    for (final i in indices) {
      if (i >= fields.length) continue;
      final cleaned = _cleanField(fields[i]);
      if (cleaned.isNotEmpty && !_numericRegex.hasMatch(cleaned)) {
        parts.add(cleaned);
      }
    }
    return parts.join('\n');
  }

  static final _brRegex = RegExp(r'<br\s*/?>',caseSensitive: false);
  static final _blockCloseRegex = RegExp(r'</(?:div|p|li|tr)>', caseSensitive: false);
  static final _multiNewlineRegex = RegExp(r'\n{3,}');

  static String _cleanField(String raw) {
    var text = raw;
    text = text.replaceAllMapped(_clozeRegex, (m) => m.group(1) ?? '');
    text = text.replaceAll(_brRegex, '\n');
    text = text.replaceAll(_blockCloseRegex, '\n');
    text = text.replaceAll(_htmlTagRegex, '');
    text = text.replaceAll('&nbsp;', ' ');
    text = text.replaceAll('&amp;', '&');
    text = text.replaceAll('&lt;', '<');
    text = text.replaceAll('&gt;', '>');
    text = text.replaceAll('&quot;', '"');
    text = text.replaceAll('&#39;', "'");
    text = text.replaceAll(_multiNewlineRegex, '\n\n');
    text = text.trim();
    return text;
  }
}
