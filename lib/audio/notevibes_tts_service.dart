import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class NotevibesNarration {
  const NotevibesNarration({
    required this.file,
    required this.credits,
    required this.durationSeconds,
    this.estimatedCredits = 0,
  });

  final File file;
  final int credits;
  final int estimatedCredits;
  final double durationSeconds;
}

/// A voice returned by Notevibes' documented /voices endpoint.
class NotevibesVoice {
  const NotevibesVoice({
    required this.id,
    required this.name,
    required this.locale,
    required this.gender,
    this.description = '',
    this.accent = '',
    this.sampleUrl,
    this.source = 'catalog',
    this.status,
  });

  final String id;
  final String name;
  final String locale;
  final String gender;
  final String description;
  final String accent;
  final String? sampleUrl;
  final String source;
  final String? status;

  factory NotevibesVoice.fromJson(Map<String, dynamic> json, String source) {
    final sample = Uri.tryParse(json['sampleUrl']?.toString() ?? '');
    final safeSample = sample != null &&
            sample.scheme == 'https' &&
            sample.host == 'storage.googleapis.com'
        ? sample.toString()
        : null;
    final bestFor = json['bestFor'];
    return NotevibesVoice(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['id']?.toString() ?? 'Voice',
      locale: json['locale']?.toString() ?? '',
      gender: json['gender']?.toString().toLowerCase() ?? '',
      description: [
        json['description']?.toString(),
        if (bestFor is List && bestFor.isNotEmpty)
          'Best for: ${bestFor.map((item) => item.toString()).join(', ')}',
      ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · '),
      accent: json['accent']?.toString() ?? '',
      sampleUrl: safeSample,
      source: source,
      status: json['status']?.toString(),
    );
  }
}

/// Optional cloud narration. The API key is stored in Android encrypted
/// storage. The documented TTS API accepts plain text and one voice per job.
class NotevibesTtsService {
  NotevibesTtsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static final _secure = FlutterSecureStorage();
  static const _keyName = 'mms.notevibes.api_key';
  static const _base = Uri.https('notevibes.com', '/api/tts/');

  String _voiceStorageKey(String locale, String preferredName) =>
      'mms.notevibes.voice.$locale.${preferredName.toLowerCase()}';

  Future<bool> hasApiKey() async =>
      (await _secure.read(key: _keyName))?.isNotEmpty == true;

  Future<void> saveApiKey(String value) async {
    final key = value.trim();
    if (!key.startsWith('nvb_') ||
        key.length < 12 ||
        key.contains(RegExp(r'\s'))) {
      throw const FormatException('Enter a valid Notevibes API key.');
    }
    await _secure.write(key: _keyName, value: key);
  }

  Future<void> clearApiKey() => _secure.delete(key: _keyName);

  Future<String> _token() async {
    final token = await _secure.read(key: _keyName);
    if (token == null || token.isEmpty) {
      throw StateError('Connect your Notevibes API key first.');
    }
    return token;
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  String localeFor(String language, {String? bengaliLocale}) =>
      switch (language) {
        'bn' => bengaliLocale == 'bn-IN' ? 'bn-IN' : 'bn-BD',
        'hi' => 'hi-IN',
        _ => 'en-US',
      };

  Future<List<NotevibesVoice>> listVoices({
    required String locale,
    String? gender,
  }) async {
    final token = await _token();
    final query = <String, String>{'locale': locale};
    if (gender != null) query['gender'] = gender.toLowerCase();
    final response = await _client
        .get(_base.resolve('voices').replace(queryParameters: query),
            headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    final json = _decode(response);
    if (response.statusCode != 200) {
      throw HttpException(
          json['error']?.toString() ?? 'Could not load Notevibes voices.');
    }

    final voices = <NotevibesVoice>[];
    for (final key in ['catalog', 'library', 'cloned']) {
      final rows = json[key];
      if (rows is! List) continue;
      for (final row in rows.whereType<Map>()) {
        final voice = NotevibesVoice.fromJson(
            Map<String, dynamic>.from(row), key);
        if (voice.id.isEmpty) continue;
        if (voice.status != null && voice.status != 'ready') continue;
        if (voice.locale.isNotEmpty &&
            voice.locale.toLowerCase() != locale.toLowerCase()) {
          continue;
        }
        if (key == 'cloned' && voice.locale.isEmpty) continue;
        if (gender != null && voice.gender.isNotEmpty &&
            voice.gender != gender.toLowerCase()) {
          continue;
        }
        voices.add(voice);
      }
    }
    return voices;
  }

  Future<String?> savedVoiceId(
    String language, {
    required bool female,
    String? locale,
    String preferredName = '',
  }) =>
      _secure.read(
        key: _voiceStorageKey(
          locale ?? localeFor(language),
          preferredName.isEmpty ? (female ? 'Aoede' : 'Sadachbia') : preferredName,
        ),
      );

  Future<NotevibesVoice> resolveVoiceDetails(
    String language, {
    required bool female,
    String? locale,
    String? preferredName,
  }) async {
    final selectedLocale = locale ?? localeFor(language);
    final gender = female ? 'female' : 'male';
    final voices = await listVoices(locale: selectedLocale, gender: gender);
    if (voices.isEmpty) {
      throw StateError(
        'Notevibes has no ready $gender voice for $selectedLocale. '
        'Try another Bengali region or narrator.',
      );
    }

    final preferred = (preferredName?.trim().isNotEmpty ?? false)
        ? preferredName!.trim()
        : (female ? 'Aoede' : 'Sadachbia');
    final sorted = [...voices]..sort((a, b) {
        int priority(NotevibesVoice voice) {
          if (voice.name.toLowerCase() == preferred.toLowerCase() ||
              voice.id.toLowerCase().endsWith('-${preferred.toLowerCase()}')) {
            return 0;
          }
          if (voice.source == 'library' &&
              voice.description.toLowerCase().contains('audiobook')) {
            return 1;
          }
          if (voice.source == 'catalog') return 2;
          return 3;
        }

        return priority(a).compareTo(priority(b));
      });

    final selected = sorted.first;
    await _secure.write(
      key: _voiceStorageKey(selectedLocale, preferred),
      value: selected.id,
    );
    return selected;
  }

  Future<String> resolveVoice(
    String language, {
    required bool female,
    String? locale,
    String? preferredName,
  }) async =>
      (await resolveVoiceDetails(
        language,
        female: female,
        locale: locale,
        preferredName: preferredName,
      )).id;

  int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  Future<File?> cachedNarration({
    required String title,
    required String text,
    required String voice,
  }) async {
    final directory = await getApplicationSupportDirectory();
    final folder = Directory('${directory.path}/mms_narration');
    final safeTitle = title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeVoice = voice.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      '${folder.path}/${safeTitle}_${safeVoice}_${_stableHash('$voice|$text')}.mp3',
    );
    return await file.exists() ? file : null;
  }

  Map<String, dynamic> _body({
    required String title,
    required String text,
    required String voice,
  }) =>
      {
        'title': title,
        'content': text,
        'voice': voice,
      };

  List<String> _splitLongParagraph(String paragraph, int maxBytes) {
    final sentences = paragraph
        .split(RegExp(r'(?<=[.!?।॥…])\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();
    final result = <String>[];
    var current = '';

    void flush() {
      if (current.trim().isNotEmpty) result.add(current.trim());
      current = '';
    }

    for (final sentence in sentences) {
      if (utf8.encode(sentence).length > maxBytes) {
        flush();
        for (final word in sentence.split(RegExp(r'\s+'))) {
          if (utf8.encode(word).length > maxBytes) {
            throw const FormatException(
              'A single unbroken text token is too large to narrate safely.',
            );
          }
          final candidate = current.isEmpty ? word : '$current $word';
          if (utf8.encode(candidate).length > maxBytes) {
            flush();
            current = word;
          } else {
            current = candidate;
          }
        }
        flush();
        continue;
      }

      final candidate = current.isEmpty ? sentence : '$current $sentence';
      if (utf8.encode(candidate).length > maxBytes) {
        flush();
        current = sentence;
      } else {
        current = candidate;
      }
    }
    flush();
    return result;
  }

  List<String> splitBookText(String text) {
    const maxChunkBytes = 900000;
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
      if (utf8.encode(paragraph).length > maxChunkBytes) {
        flush();
        chunks.addAll(_splitLongParagraph(paragraph, maxChunkBytes));
        continue;
      }
      final candidate = current.isEmpty ? paragraph : '$current\n\n$paragraph';
      if (utf8.encode(candidate).length > maxChunkBytes) {
        flush();
        current = paragraph;
      } else {
        current = candidate;
      }
    }
    flush();
    if (chunks.length > 500) {
      throw const FormatException(
        'This book needs more than 500 narration parts. Split it into smaller volumes first.',
      );
    }
    return chunks;
  }

  Future<List<File>?> cachedBookNarrations({
    required String title,
    required String text,
    required String voice,
  }) async {
    final chunks = splitBookText(text);
    final files = <File>[];
    for (var index = 0; index < chunks.length; index++) {
      final file = await cachedNarration(
        title: title + ' · Part ' + (index + 1).toString(),
        text: chunks[index],
        voice: voice,
      );
      if (file == null) return null;
      files.add(file);
    }
    return files;
  }

  Future<List<NotevibesNarration>> generateBook({
    required String title,
    required String text,
    required String voice,
    void Function(int part, int total)? onPartProgress,
    void Function(String status)? onStatus,
    void Function(int cumulativeCredits)? onEstimatedCredits,
  }) async {
    final chunks = splitBookText(text);
    final narrations = <NotevibesNarration>[];
    var estimatedTotal = 0;

    for (var index = 0; index < chunks.length; index++) {
      final partTitle = '$title · Part ${index + 1}';
      final partText = chunks[index];
      onPartProgress?.call(index + 1, chunks.length);

      final cached = await cachedNarration(
        title: partTitle,
        text: partText,
        voice: voice,
      );
      if (cached != null) {
        narrations.add(NotevibesNarration(
          file: cached,
          credits: 0,
          durationSeconds: 0,
        ));
        continue;
      }

      final narration = await generate(
        title: partTitle,
        text: partText,
        voice: voice,
        onStatus: (status) => onStatus?.call(status),
        onEstimatedCredits: (credits) {
          estimatedTotal += credits;
          onEstimatedCredits?.call(estimatedTotal);
        },
      );
      narrations.add(narration);
    }
    return narrations;
  }

  Future<NotevibesNarration> generate({
    required String title,
    required String text,
    required String voice,
    void Function(String status)? onStatus,
    void Function(int credits)? onEstimatedCredits,
  }) async {
    final token = await _token();
    if (text.trim().isEmpty) {
      throw const FormatException('There is no readable text to narrate.');
    }
    if (utf8.encode(text).length > 1047552) {
      throw const FormatException(
        'This book is too large for one Notevibes narration job. '
        'Split it into smaller sections first.',
      );
    }

    // The documented API is plain-text, single-voice. Do not send undocumented
    // style/SSML/dryRun fields or make a second "estimate" request that could
    // accidentally create and charge for a duplicate job.
    final requestBody = _body(title: title, text: text, voice: voice);
    final key = 'mms-${_stableHash('$title|$voice|$text')}';
    final created = await _client
        .post(
          _base.resolve('create'),
          headers: {..._headers(token), 'Idempotency-Key': key},
          body: jsonEncode(requestBody),
        )
        .timeout(const Duration(seconds: 45));
    final createdJson = _decode(created);
    if (created.statusCode != 202 && created.statusCode != 200) {
      throw HttpException(
          createdJson['error']?.toString() ?? 'Notevibes could not start narration.');
    }
    final estimatedCredits =
        (createdJson['estimatedCredits'] as num?)?.toInt() ?? 0;
    if (estimatedCredits > 0) onEstimatedCredits?.call(estimatedCredits);

    final jobId = createdJson['jobId']?.toString();
    if (jobId == null || jobId.isEmpty) {
      throw const FormatException('Notevibes returned no narration job ID.');
    }

    Map<String, dynamic> job = createdJson;
    var completed = false;
    for (var attempt = 0; attempt < 240; attempt++) {
      final status = job['status']?.toString() ?? 'processing';
      onStatus?.call(status);
      if (status == 'completed') {
        completed = true;
        break;
      }
      if (status == 'failed') {
        throw HttpException(
            job['error']?.toString() ?? 'Notevibes narration failed.');
      }
      await Future.delayed(const Duration(seconds: 3));
      final poll = await _client
          .get(_base.resolve('jobs/$jobId'), headers: _headers(token))
          .timeout(const Duration(seconds: 30));
      job = _decode(poll);
      if (poll.statusCode != 200) {
        throw HttpException(
            job['error']?.toString() ?? 'Could not check narration progress.');
      }
    }
    if (!completed) {
      throw TimeoutException(
        'Narration is taking longer than expected. Check your Notevibes jobs and try again.',
      );
    }

    final result = job['result'];
    final audioUrl = result is Map ? result['audioUrl']?.toString() : null;
    if (audioUrl == null) {
      throw const FormatException('Notevibes completed without an audio file.');
    }
    final uri = Uri.tryParse(audioUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.host != 'storage.googleapis.com') {
      throw const FormatException(
          'Notevibes returned an unexpected audio download link.');
    }
    final audio = await _client.get(uri).timeout(const Duration(minutes: 3));
    if (audio.statusCode != 200 || audio.bodyBytes.isEmpty) {
      throw HttpException('Could not download the generated narration.');
    }

    final directory = await getApplicationSupportDirectory();
    final folder = Directory('${directory.path}/mms_narration');
    await folder.create(recursive: true);
    final safe = title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeVoice = voice.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      '${folder.path}/${safe}_${safeVoice}_${_stableHash('$voice|$text')}.mp3',
    );
    await file.writeAsBytes(audio.bodyBytes, flush: true);

    final credits = result is Map && result['credits'] is Map
        ? (((result['credits'] as Map)['total'] as num?)?.toInt() ?? 0)
        : 0;
    final duration =
        result is Map ? ((result['duration'] as num?)?.toDouble() ?? 0) : 0.0;
    return NotevibesNarration(
      file: file,
      credits: credits,
      estimatedCredits: estimatedCredits,
      durationSeconds: duration,
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  void dispose() => _client.close();
}
