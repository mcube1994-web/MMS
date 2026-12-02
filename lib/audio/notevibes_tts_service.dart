import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class NotevibesQuote {
  const NotevibesQuote({required this.estimatedCredits, required this.currentBalance, required this.sufficient});
  final int estimatedCredits, currentBalance;
  final bool sufficient;
}

class NotevibesNarration {
  const NotevibesNarration({required this.file, required this.credits, required this.durationSeconds});
  final File file;
  final int credits;
  final double durationSeconds;
}

/// Optional Notevibes cloud narration. API credentials are stored in Android
/// encrypted storage, never in source code or SharedPreferences.
class NotevibesTtsService {
  NotevibesTtsService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  static const _secure = FlutterSecureStorage();
  static const _keyName = 'mms.notevibes.api_key';
  static const _base = Uri.https('notevibes.com', '/api/tts/');
  String _voiceStorageKey(String language, bool female) => 'mms.notevibes.voice.$language.${female ? 'female' : 'male'}';


  Future<bool> hasApiKey() async => (await _secure.read(key: _keyName))?.isNotEmpty == true;
  Future<void> saveApiKey(String value) async {
    final key = value.trim();
    if (!key.startsWith('nvb_') || key.length < 12 || key.contains(RegExp(r'\s'))) {
      throw const FormatException('Enter a valid Notevibes API key.');
    }
    await _secure.write(key: _keyName, value: key);
  }
  Future<void> clearApiKey() => _secure.delete(key: _keyName);

  Future<String> _token() async {
    final token = await _secure.read(key: _keyName);
    if (token == null || token.isEmpty) throw StateError('Connect your Notevibes API key first.');
    return token;
  }

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token', 'Content-Type': 'application/json', 'Accept': 'application/json',
  };

  String localeFor(String language) => switch (language) {
    'bn' => 'bn-BD', 'hi' => 'hi-IN', _ => 'en-US',
  };

  Future<String?> savedVoiceId(String language, {required bool female}) =>
      _secure.read(key: _voiceStorageKey(language, female));

  Future<String> resolveVoice(String language, {required bool female}) async {
    final token = await _token();
    final locale = localeFor(language);
    final gender = female ? 'female' : 'male';
    final uri = _base.resolve('voices').replace(queryParameters: {
      'locale': locale, 'gender': gender,
      'bestFor': 'audiobook narration', 'energy': 'calm', 'tempo': 'slow', 'q': 'warm bedtime storyteller', 'limit': '20',
    });
    var response = await _client.get(uri, headers: _headers(token)).timeout(const Duration(seconds: 30));
    var json = _decode(response);
    if (response.statusCode != 200) {
      throw HttpException(json['error']?.toString() ?? 'Could not load Notevibes voices.');
    }
    List<Map<String, dynamic>> entries(String key) {
      final value = json[key];
      return value is List ? value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList() : <Map<String, dynamic>>[];
    }
    var choices = [...entries('library'), ...entries('catalog')];
    choices = choices.where((item) =>
      item['gender']?.toString().toLowerCase() == gender &&
      (item['id']?.toString().isNotEmpty ?? false)
    ).toList();
    if (choices.isEmpty) {
      final fallback = _base.resolve('voices').replace(queryParameters: {'language': language, 'gender': gender, 'q': 'warm bedtime storyteller', 'limit': '50'});
      response = await _client.get(fallback, headers: _headers(token)).timeout(const Duration(seconds: 30));
      json = _decode(response);
      if (response.statusCode != 200) throw HttpException(json['error']?.toString() ?? 'Could not load voices for $language.');
      final library = json['library'];
      choices = library is List ? library.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).where((item) =>
        item['gender']?.toString().toLowerCase() == gender &&
        (item['id']?.toString().isNotEmpty ?? false)
      ).toList() : <Map<String, dynamic>>[];
      final catalog = json['catalog'];
      if (choices.isEmpty && catalog is List) {
        choices = catalog.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).where((item) =>
          item['gender']?.toString().toLowerCase() == gender &&
          (item['id']?.toString().isNotEmpty ?? false)
        ).toList();
      }
    }
    final preferredCatalogName = female ? 'Aoede' : 'Sadachbia';
    choices.sort((a, b) {
      int priority(Map<String, dynamic> item) {
        final id = item['id']?.toString() ?? '';
        if (id.startsWith('lib:')) return 0;
        if (id.endsWith('-$preferredCatalogName')) return 1;
        return 2;
      }
      return priority(a).compareTo(priority(b));
    });
    final ready = choices.where((item) => item['status'] == null || item['status'] == 'ready').toList();
    if (ready.isEmpty) {
      throw StateError('Notevibes has no ready $gender audiobook voice for $locale. Choose another language or narrator.');
    }
    final id = ready.first['id'].toString();
    await _secure.write(key: _voiceStorageKey(language, female), value: id);
    return id;
  }

  Map<String, dynamic> _body({
    required String title, required String text, required String voice,
    required String style, bool dryRun = false,
  }) => {
    'title': title, 'content': text, 'voice': voice,
    'style': style.length > 200 ? style.substring(0, 200) : style,
    if (dryRun) 'dryRun': true,
  };

  int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  Future<File?> cachedNarration({required String title, required String text, required String voice}) async {
    final directory = await getApplicationSupportDirectory();
    final folder = Directory('${directory.path}/mms_narration');
    final safeTitle = title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeVoice = voice.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${folder.path}/${safeTitle}_${safeVoice}_${_stableHash('$voice|$text')}.mp3');
    return await file.exists() ? file : null;
  }

  String _styleFor(String languageCode) {
    final language = languageCode == 'bn' ? 'Bangladeshi Bengali'
        : (languageCode == 'hi' ? 'natural Hindi' : 'natural English');
    return 'Warm late-night radio narrator; $language storytelling, gentle emotion, clear diction, slow unhurried pacing, soft sentence pauses. Preserve every original word.';
  }

  Future<NotevibesQuote> estimate({
    required String title, required String text, required String voice, required String language,
  }) async {
    final token = await _token();
    if (utf8.encode(text).length > 1047552) throw const FormatException('This book is too large for one Notevibes narration job. Split it into smaller sections first.');
    final response = await _client.post(_base.resolve('create'),
      headers: _headers(token),
      body: jsonEncode(_body(title: title, text: text, voice: voice, style: _styleFor(language), dryRun: true)),
    ).timeout(const Duration(seconds: 30));
    final json = _decode(response);
    if (response.statusCode != 200) throw HttpException(json['error']?.toString() ?? 'Could not estimate Notevibes narration cost.');
    return NotevibesQuote(
      estimatedCredits: (json['estimatedCredits'] as num?)?.toInt() ?? 0,
      currentBalance: (json['currentBalance'] as num?)?.toInt() ?? 0,
      sufficient: json['sufficient'] == true,
    );
  }

  Future<NotevibesNarration> generate({
    required String title, required String text, required String voice, required String language,
    void Function(String status)? onStatus,
  }) async {
    final token = await _token();
    if (utf8.encode(text).length > 1047552) throw const FormatException('This book is too large for one Notevibes narration job. Split it into smaller sections first.');
    final requestBody = _body(title: title, text: text, voice: voice, style: _styleFor(language));
    final key = 'mms-${_stableHash('$title|$voice|$text')}';
    final created = await _client.post(_base.resolve('create'),
      headers: {..._headers(token), 'Idempotency-Key': key},
      body: jsonEncode(requestBody),
    ).timeout(const Duration(seconds: 45));
    final createdJson = _decode(created);
    if (created.statusCode != 202 && created.statusCode != 200) {
      throw HttpException(createdJson['error']?.toString() ?? 'Notevibes could not start narration.');
    }
    final jobId = createdJson['jobId']?.toString();
    if (jobId == null || jobId.isEmpty) throw const FormatException('Notevibes returned no narration job ID.');
    Map<String, dynamic> job = createdJson;
    var completed = false;
    for (var attempt = 0; attempt < 240; attempt++) {
      final status = job['status']?.toString() ?? 'processing';
      onStatus?.call(status);
      if (status == 'completed') { completed = true; break; }
      if (status == 'failed') throw HttpException(job['error']?.toString() ?? 'Notevibes narration failed.');
      await Future.delayed(const Duration(seconds: 3));
      final poll = await _client.get(_base.resolve('jobs/$jobId'), headers: _headers(token))
          .timeout(const Duration(seconds: 30));
      job = _decode(poll);
      if (poll.statusCode != 200) throw HttpException(job['error']?.toString() ?? 'Could not check narration progress.');
    }
    if (!completed) throw TimeoutException('Narration is taking longer than expected. Check your Notevibes jobs and try again.');
    final result = job['result'];
    final audioUrl = result is Map ? result['audioUrl']?.toString() : null;
    if (audioUrl == null) throw const FormatException('Notevibes completed without an audio file.');
    final uri = Uri.tryParse(audioUrl);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority || uri.host != 'storage.googleapis.com') {
      throw const FormatException('Notevibes returned an unexpected audio download link.');
    }
    final audio = await _client.get(uri).timeout(const Duration(minutes: 3));
    if (audio.statusCode != 200 || audio.bodyBytes.isEmpty) throw HttpException('Could not download the generated narration.');
    final directory = await getApplicationSupportDirectory();
    final folder = Directory('${directory.path}/mms_narration');
    await folder.create(recursive: true);
    final safe = title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeVoice = voice.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${folder.path}/${safe}_${safeVoice}_${_stableHash('$voice|$text')}.mp3');
    await file.writeAsBytes(audio.bodyBytes, flush: true);
    final credits = result is Map && result['credits'] is Map
        ? (((result['credits'] as Map)['total'] as num?)?.toInt() ?? 0) : 0;
    final duration = result is Map ? ((result['duration'] as num?)?.toDouble() ?? 0) : 0.0;
    return NotevibesNarration(file: file, credits: credits, durationSeconds: duration);
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    } catch (_) { return <String, dynamic>{}; }
  }

  void dispose() => _client.close();
}
