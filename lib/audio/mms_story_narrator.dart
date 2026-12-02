import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

/// Sentence-aware narration over the device's installed TTS voice.
/// Voice quality and offline availability depend on the installed speech engine.
class MmsStoryNarrator {
  MmsStoryNarrator() {
    _tts.awaitSpeakCompletion(true);
    _tts.setSpeechRate(0.43);
    _tts.setPitch(0.96);
    _tts.setVolume(0.78);
  }

  final FlutterTts _tts = FlutterTts();
  List<String> _segments = const [];
  int _nextSegment = 0;
  bool _cancelled = false;
  bool _paused = false;
  bool _speaking = false;

  bool get isSpeaking => _speaking;
  bool get isPaused => _paused;

  static const supportedLanguages = <String, String>{
    'en-US': 'English',
    'bn-BD': 'বাংলা',
    'hi-IN': 'हिन्दी',
  };

  Future<bool> isLanguageAvailable(String language) async {
    if (!supportedLanguages.containsKey(language)) return false;
    try {
      final result = await _tts.isLanguageAvailable(language);
      return result == true || result == 1;
    } catch (_) {
      return false;
    }
  }

  List<String> _makeSegments(String text) {
    // Preserve sentence punctuation so the speech engine can phrase naturally.
    final normalized = text
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    if (normalized.isEmpty) return const [];
    final paragraphs = normalized.split(RegExp(r'\n\s*\n'));
    final result = <String>[];
    for (final paragraph in paragraphs) {
      final sentences = paragraph
          .split(RegExp(r'(?<=[.!?।॥…])\s+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      result.addAll(sentences);
    }
    return result;
  }

  Future<void> start(
    String text, {
    required String language,
    required double rate,
    required void Function(int current, int total) onProgress,
  }) async {
    if (!supportedLanguages.containsKey(language)) {
      throw ArgumentError.value(language, 'language', 'Unsupported narration language');
    }
    if (!await isLanguageAvailable(language)) {
      throw StateError('No installed speech voice is available for $language. Install an offline voice in Android Text-to-speech settings.');
    }
    _segments = _makeSegments(text);
    _nextSegment = 0;
    _cancelled = false;
    _paused = false;
    await _tts.setLanguage(language);
    await _tts.setSpeechRate(rate.clamp(0.32, 0.55).toDouble());
    await _tts.setPitch(0.96);
    await _tts.setVolume(0.78);
    await _continue(onProgress);
  }

  Future<void> resume({
    required void Function(int current, int total) onProgress,
  }) async {
    if (!_paused || _segments.isEmpty) return;
    _cancelled = false;
    _paused = false;
    await _continue(onProgress);
  }

  Future<void> _continue(void Function(int, int) onProgress) async {
    _speaking = true;
    try {
      while (!_cancelled && !_paused && _nextSegment < _segments.length) {
        final sentence = _segments[_nextSegment];
        onProgress(_nextSegment + 1, _segments.length);
        await _tts.speak(sentence);
        if (_cancelled || _paused) break;
        _nextSegment++;
        final pause = sentence.endsWith('?') || sentence.endsWith('!') ||
                sentence.endsWith('।') || sentence.endsWith('॥')
            ? const Duration(milliseconds: 650)
            : sentence.endsWith('…')
                ? const Duration(milliseconds: 950)
                : const Duration(milliseconds: 420);
        await Future<void>.delayed(pause);
      }
    } finally {
      _speaking = false;
    }
  }

  Future<void> pause() async {
    _paused = true;
    await _tts.stop();
  }

  Future<void> stop() async {
    _cancelled = true;
    _paused = false;
    _nextSegment = 0;
    await _tts.stop();
  }

  Future<void> dispose() async {
    await stop();
  }
}
