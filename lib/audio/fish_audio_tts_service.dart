import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class NarrationCancelledException implements Exception {
  const NarrationCancelledException();
  @override
  String toString() => 'Narration generation was cancelled.';
}

/// Fish Audio's explicitly free developer TTS model.
/// The model header is pinned to s2.1-pro-free: never silently fall back
/// to a paid Fish Audio model.
class FishAudioTtsService {
  FishAudioTtsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _secure = FlutterSecureStorage();
  static const _keyName = 'mms.fishaudio.api_key';
  static const _voiceName = 'mms.fishaudio.reference_id';
  static final Uri _ttsUri = Uri.https('api.fish.audio', '/v1/tts');
  static const model = 's2.1-pro-free';

  Future<bool> hasApiKey() async =>
      (await _secure.read(key: _keyName))?.trim().isNotEmpty == true;

  Future<void> saveApiKey(String value) async {
    final key = value.trim();
    if (key.length < 12 || key.contains(RegExp(r'\s'))) {
      throw const FormatException('Enter a valid Fish Audio API key.');
    }
    await _secure.write(key: _keyName, value: key);
  }

  Future<String?> savedReferenceId() => _secure.read(key: _voiceName);

  Future<void> saveReferenceId(String value) async {
    final id = value.trim();
    if (id.isEmpty) {
      await _secure.delete(key: _voiceName);
      return;
    }
    if (id.length > 160 || id.contains(RegExp(r'\s'))) {
      throw const FormatException('Enter a valid Fish Audio voice/model ID.');
    }
    await _secure.write(key: _voiceName, value: id);
  }

  Future<String> _token() async {
    final key = (await _secure.read(key: _keyName))?.trim();
    if (key == null || key.isEmpty) {
      throw StateError('Connect a Fish Audio API key first.');
    }
    return key;
  }

  String _languageTag(String locale) {
    if (locale.startsWith('bn')) return 'bn';
    if (locale.startsWith('hi')) return 'hi';
    if (locale.startsWith('en')) return 'en';
    return locale;
  }

  String _cacheKey(String title, String text, String voice, String locale) {
    final source = utf8.encode('$model|$locale|$voice|$title|$text');
    var a = 0x811c9dc5;
    var b = 0x9e3779b9;
    for (final byte in source) {
      a = ((a ^ byte) * 0x01000193) & 0xffffffff;
      b = ((b ^ byte) * 0x85ebca6b) & 0xffffffff;
    }
    return a.toRadixString(16).padLeft(8, '0') +
        b.toRadixString(16).padLeft(8, '0');
  }

  Future<File?> cachedNarration({
    required String title,
    required String text,
    required String voice,
    required String locale,
  }) async {
    final key = _cacheKey(title, text, voice, locale);
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/mms_fish_narration/$key.mp3');
    return await file.exists() && await file.length() > 128 ? file : null;
  }

  List<String> splitBookText(String text) {
    const maxChunkBytes = 18000;
    final normalized = text.replaceAll(RegExp(r'\r\n?'), '\n').trim();
    if (normalized.isEmpty) {
      throw const FormatException('There is no readable text to narrate.');
    }

    final chunks = <String>[];
    var current = '';

    void flush() {
      if (current.trim().isNotEmpty) chunks.add(current.trim());
      current = '';
    }

    for (final paragraph in normalized
        .split(RegExp(r'\n{2,}'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)) {
      final sentences = paragraph
          .split(RegExp(r'(?<=[.!?।॥…])\s+'))
          .where((part) => part.trim().isNotEmpty);
      for (final sentence in sentences) {
        if (utf8.encode(sentence).length > maxChunkBytes) {
          flush();
          var piece = '';
          for (final word in sentence.split(RegExp(r'\s+'))) {
            if (utf8.encode(word).length > maxChunkBytes) {
              throw const FormatException('A single text token is too long to narrate.');
            }
            final candidate = piece.isEmpty ? word : '$piece $word';
            if (utf8.encode(candidate).length > maxChunkBytes) {
              if (piece.isNotEmpty) chunks.add(piece);
              piece = word;
            } else {
              piece = candidate;
            }
          }
          if (piece.isNotEmpty) chunks.add(piece);
          continue;
        }
        final separator = current.isEmpty || current.endsWith('\n\n') ? '' : ' ';
        final candidate = '$current$separator$sentence';
        if (utf8.encode(candidate).length > maxChunkBytes) {
          flush();
          current = sentence;
        } else {
          current = candidate;
        }
      }
      if (current.isNotEmpty) {
        final withParagraphBreak = '$current\n\n';
        if (utf8.encode(withParagraphBreak).length <= maxChunkBytes) {
          current = withParagraphBreak;
        } else {
          flush();
        }
      }
    }
    flush();
    if (chunks.length > 500) {
      throw const FormatException('This book is too long for one narration session.');
    }
    return chunks;
  }

  Future<File> _generatePart({
    required String title,
    required String text,
    required String referenceId,
    required String locale,
  }) async {
    final token = await _token();
    final headers = <String, String>{
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'audio/mpeg',
      'model': model,
    };
    final body = <String, dynamic>{
      'text': text,
      'format': 'mp3',
      'mp3_bitrate': 128,
      'language': _languageTag(locale),
      'latency': 'normal',
      'temperature': 0.7,
      'top_p': 0.7,
      'prosody': <String, dynamic>{
        // Playback speed is adjusted locally in Media3; keep source prosody natural.
        'speed': 1.0,
        'normalize_loudness': true,
      },
    };
    if (referenceId.isNotEmpty) body['reference_id'] = referenceId;

    final response = await _client
        .post(_ttsUri, headers: headers, body: jsonEncode(body))
        .timeout(const Duration(minutes: 4));
    if (response.statusCode != 200) {
      String detail = 'Fish Audio request failed (HTTP ${response.statusCode}).';
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map) {
          detail = decoded['message']?.toString() ??
              decoded['detail']?.toString() ??
              decoded['error']?.toString() ??
              detail;
        }
      } catch (_) {}
      if (response.statusCode == 402) {
        throw HttpException('Free Fish Audio model unavailable or access denied. No paid model was used. $detail');
      }
      if (response.statusCode == 429) {
        throw HttpException('Fish Audio rate limit reached. Wait and retry. $detail');
      }
      throw HttpException(detail);
    }
    final audio = response.bodyBytes;
    if (audio.length < 128 ||
        !(audio[0] == 0x49 && audio[1] == 0x44 && audio[2] == 0x33) &&
        !(audio[0] == 0xFF && (audio[1] & 0xE0) == 0xE0)) {
      throw const FormatException('Fish Audio returned an invalid MP3 response.');
    }

    final dir = Directory('${(await getApplicationSupportDirectory()).path}/mms_fish_narration');
    await dir.create(recursive: true);
    final key = _cacheKey(title, text, referenceId, locale);
    final file = File('${dir.path}/$key.mp3');
    await file.writeAsBytes(audio, flush: true);
    return file;
  }

  Future<List<File>> generateBook({
    required String title,
    required String text,
    required String referenceId,
    required String locale,
    void Function(int part, int total)? onPartProgress,
    void Function(String status)? onStatus,
    bool Function()? isCancelled,
  }) async {
    final chunks = splitBookText(text);
    final files = <File>[];
    for (var i = 0; i < chunks.length; i++) {
      if (isCancelled?.call() == true) throw const NarrationCancelledException();
      final partTitle = '$title · Part ${i + 1}';
      final part = chunks[i];
      onPartProgress?.call(i + 1, chunks.length);
      final cached = await cachedNarration(
        title: partTitle,
        text: part,
        voice: referenceId,
        locale: locale,
      );
      if (cached != null) {
        files.add(cached);
        continue;
      }
      onStatus?.call('Generating free Fish Audio narration part ${i + 1}/${chunks.length}…');
      files.add(await _generatePart(
        title: partTitle,
        text: part,
        referenceId: referenceId,
        locale: locale,
      ));
      if (isCancelled?.call() == true) throw const NarrationCancelledException();
    }
    return files;
  }

  Future<List<File>?> cachedBookNarrations({
    required String title,
    required String text,
    required String referenceId,
    required String locale,
  }) async {
    final chunks = splitBookText(text);
    final files = <File>[];
    for (var i = 0; i < chunks.length; i++) {
      final file = await cachedNarration(
        title: '$title · Part ${i + 1}',
        text: chunks[i],
        voice: referenceId,
        locale: locale,
      );
      if (file == null) return null;
      files.add(file);
    }
    return files;
  }

  void dispose() => _client.close();
}
