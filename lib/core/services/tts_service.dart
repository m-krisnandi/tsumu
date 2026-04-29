import 'dart:io';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  static TtsService get instance => _instance;

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _isSpeaking = false;
  List<String> _engines = [];

  static final _japaneseRegex = RegExp(r'[\u3040-\u309F\u30A0-\u30FF\u4E00-\u9FAF]');
  static final _myanmarRegex = RegExp(r'[\u1000-\u109F]');
  static final _cjkRegex = RegExp(r'[\u4E00-\u9FFF]');
  static final _latinRegex = RegExp(r'[a-zA-Z]');

  Future<void> _init() async {
    if (_initialized) return;

    if (Platform.isAndroid) {
      try {
        final raw = await _tts.getEngines as List<dynamic>?;
        _engines = raw?.map((e) => e.toString()).toList() ?? [];
      } catch (_) {}
    }

    await _tts.setVolume(1.0);
    await _tts.setPitch(1.05);
    await _tts.setSpeechRate(Platform.isIOS ? 0.48 : 0.45);

    await _tts.awaitSpeakCompletion(true);

    _tts.setStartHandler(() => _isSpeaking = true);
    _tts.setCompletionHandler(() => _isSpeaking = false);
    _tts.setCancelHandler(() => _isSpeaking = false);
    _tts.setErrorHandler((_) => _isSpeaking = false);

    _initialized = true;
  }

  static const _langNames = {
    'ja': 'Japanese',
    'my': 'Myanmar',
    'zh': 'Chinese',
    'id': 'Indonesian',
    'en': 'English',
  };

  String? _lastDetectedLang;

  String get lastDetectedLanguage =>
      _langNames[_lastDetectedLang] ?? _lastDetectedLang ?? 'Unknown';

  List<String> _detectLanguageCodes(String text) {
    if (_japaneseRegex.hasMatch(text)) { _lastDetectedLang = 'ja'; return ['ja-JP', 'ja', 'jpn']; }
    if (_myanmarRegex.hasMatch(text)) { _lastDetectedLang = 'my'; return ['my-MM', 'my', 'mya']; }
    if (_cjkRegex.hasMatch(text)) { _lastDetectedLang = 'zh'; return ['zh-CN', 'zh', 'cmn']; }

    if (_latinRegex.hasMatch(text)) {
      final lower = text.toLowerCase();
      const idWords = ['adalah', 'dan', 'yang', 'untuk', 'dengan', 'dari',
          'ini', 'itu', 'tidak', 'atau', 'juga', 'sudah', 'akan', 'bisa',
          'apa', 'ada', 'saya', 'kamu', 'dia', 'kami', 'mereka', 'ke', 'di'];
      final words = lower.split(RegExp(r'\s+'));
      final idCount = words.where((w) => idWords.contains(w)).length;
      if (idCount >= 2 || (words.length <= 3 && idCount >= 1)) {
        _lastDetectedLang = 'id';
        return ['id-ID', 'id', 'ind'];
      }
      _lastDetectedLang = 'en';
      return ['en-US', 'en', 'eng'];
    }

    _lastDetectedLang = 'en';
    return ['en-US', 'en'];
  }

  Future<bool> _trySpeak(String text, String lang) async {
    try {
      final result = await _tts.setLanguage(lang);
      if (result == 0) return false;
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> speak(String text) async {
    try {
      await _init();

      if (_isSpeaking) {
        await _tts.stop();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      final langCodes = _detectLanguageCodes(text);

      // Try all language code variants with current engine
      for (final lang in langCodes) {
        if (await _trySpeak(text, lang)) return true;
      }

      // Try other engines with all language code variants
      if (Platform.isAndroid) {
        for (final engine in _engines) {
          try {
            await _tts.setEngine(engine);
            for (final lang in langCodes) {
              if (await _trySpeak(text, lang)) return true;
            }
          } catch (_) {}
        }
      }

      return false;
    } catch (e) {
      _isSpeaking = false;
      return false;
    }
  }

  Future<void> stop() async {
    await _tts.stop();
    _isSpeaking = false;
  }
}
