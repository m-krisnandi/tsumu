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

  static final _japaneseRegex = RegExp(r'[\u3040-\u309F\u30A0-\u30FF\u4E00-\u9FAF]');
  static final _myanmarRegex = RegExp(r'[\u1000-\u109F]');
  static final _cjkRegex = RegExp(r'[\u4E00-\u9FFF]');
  static final _latinRegex = RegExp(r'[a-zA-Z]');

  Future<void> _init() async {
    if (_initialized) return;

    if (Platform.isAndroid) {
      await _tts.setEngine('com.google.android.tts');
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

  String _detectLanguage(String text) {
    if (_japaneseRegex.hasMatch(text)) return 'ja-JP';
    if (_myanmarRegex.hasMatch(text)) return 'my-MM';
    if (_cjkRegex.hasMatch(text)) return 'zh-CN';

    if (_latinRegex.hasMatch(text)) {
      final lower = text.toLowerCase();
      const idWords = ['adalah', 'dan', 'yang', 'untuk', 'dengan', 'dari',
          'ini', 'itu', 'tidak', 'atau', 'juga', 'sudah', 'akan', 'bisa',
          'apa', 'ada', 'saya', 'kamu', 'dia', 'kami', 'mereka', 'ke', 'di'];
      final words = lower.split(RegExp(r'\s+'));
      final idCount = words.where((w) => idWords.contains(w)).length;
      if (idCount >= 2 || (words.length <= 3 && idCount >= 1)) return 'id-ID';
      return 'en-US';
    }

    return 'en-US';
  }

  Future<bool> speak(String text) async {
    try {
      await _init();

      if (_isSpeaking) {
        await _tts.stop();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      final lang = _detectLanguage(text);
      final isAvailable = await _tts.isLanguageAvailable(lang);
      if (!isAvailable) return false;
      await _tts.setLanguage(lang);

      await _tts.speak(text);
      return true;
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
