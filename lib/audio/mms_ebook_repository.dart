import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MmsEbookCataloguePage {
  const MmsEbookCataloguePage({required this.books, required this.hasMore});
  final List<MmsEbook> books;
  final bool hasMore;
}

class MmsEbook {
  const MmsEbook({
    required this.id, required this.title, required this.author,
    required this.language, required this.source, this.description = '',
    this.downloadUrl, this.pageId, this.coverUrl, this.localPath,
  });
  final String id, title, author, language, source, description;
  final String? downloadUrl, coverUrl, localPath;
  final int? pageId;
  bool get isDownloaded => localPath != null;
  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'author': author, 'language': language,
    'source': source, 'description': description, 'downloadUrl': downloadUrl,
    'pageId': pageId, 'coverUrl': coverUrl, 'localPath': localPath,
  };
  factory MmsEbook.fromJson(Map<String, dynamic> json) => MmsEbook(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? 'Untitled book',
    author: json['author'] as String? ?? 'Unknown author',
    language: json['language'] as String? ?? 'en',
    source: json['source'] as String? ?? 'Unknown source',
    description: json['description'] as String? ?? '',
    downloadUrl: json['downloadUrl'] as String?,
    pageId: (json['pageId'] as num?)?.toInt(),
    coverUrl: json['coverUrl'] as String?,
    localPath: json['localPath'] as String?,
  );
  MmsEbook copyWith({String? localPath}) => MmsEbook(
    id: id, title: title, author: author, language: language, source: source,
    description: description, downloadUrl: downloadUrl, pageId: pageId,
    coverUrl: coverUrl, localPath: localPath ?? this.localPath,
  );
}

/// Read-only catalogue search; downloads are saved inside MMS app storage.
class MmsEbookRepository {
  static const int _maxBookBytes = 10 * 1024 * 1024;
  MmsEbookRepository({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  static const _storageKey = 'mms.ebooks.downloads.v1';

  Future<MmsEbookCataloguePage> search({required String query, required String language, int page = 1}) {
    final safePage = page.clamp(1, 1000).toInt();
    return language == 'en'
        ? _searchGutenberg(query, safePage)
        : _searchWikisource(query, language, safePage);
  }

  Future<MmsEbookCataloguePage> _searchGutenberg(String query, int page) async {
    final uri = Uri.https('gutendex.com', '/books/', {
      'languages': 'en', if (query.trim().isNotEmpty) 'search': query.trim(), 'page': '$page',
    });
    final response = await _client.get(uri, headers: const {
      'Accept': 'application/json', 'User-Agent': 'MMS-Ebook-Reader/1.0',
    }).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw HttpException('The English book catalogue is temporarily unavailable.');
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map || decoded['results'] is! List) {
      return const MmsEbookCataloguePage(books: [], hasMore: false);
    }
    final books = (decoded['results'] as List).whereType<Map>()
        .where((row) => row['copyright'] == false)
        .map((row) {
      final formats = row['formats'] is Map ? Map<String, dynamic>.from(row['formats'] as Map) : <String, dynamic>{};
      final textUrl = formats['text/plain; charset=utf-8'] ??
          formats['text/plain; charset=us-ascii'] ?? formats['text/plain'];
      final authors = row['authors'] is List ? row['authors'] as List : const [];
      final author = authors.whereType<Map>().map((a) => a['name']).whereType<String>().join(', ');
      final id = (row['id'] as num?)?.toInt() ?? 0;
      return MmsEbook(
        id: 'gutenberg-$id', title: row['title'] as String? ?? 'Untitled',
        author: author.isEmpty ? 'Unknown author' : author, language: 'en',
        source: 'Project Gutenberg',
        description: row['subjects'] is List
            ? (row['subjects'] as List).whereType<String>().take(3).join(' · ')
            : 'Public-domain catalogue entry',
        downloadUrl: textUrl is String ? textUrl : null,
        coverUrl: formats['image/jpeg'] as String?,
      );
    }).where((book) => book.downloadUrl != null).toList();
    return MmsEbookCataloguePage(books: List.unmodifiable(books), hasMore: decoded['next'] is String && (decoded['next'] as String).isNotEmpty);
  }

  Future<MmsEbookCataloguePage> _searchWikisource(String query, String language, int page) async {
    final host = switch (language) {
      'bn' => 'bn.wikisource.org', 'hi' => 'hi.wikisource.org', _ => 'en.wikisource.org',
    };
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'query', 'list': 'search',
      'srsearch': query.trim().isEmpty ? 'index: বই OR पुस्तक' : query.trim(),
      'srnamespace': '0', 'srlimit': '30', 'sroffset': '${(page - 1) * 30}', 'format': 'json',
      'formatversion': '2', 'origin': '*',
    });
    final response = await _client.get(uri, headers: const {
      'Accept': 'application/json', 'User-Agent': 'MMS-Ebook-Reader/1.0',
    }).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw HttpException('The ${language.toUpperCase()} book catalogue is temporarily unavailable.');
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final queryMap = decoded is Map ? decoded['query'] : null;
    final rows = queryMap is Map ? queryMap['search'] : null;
    if (rows is! List) return const MmsEbookCataloguePage(books: [], hasMore: false);
    final books = rows.whereType<Map>().map((row) {
      final title = row['title'] as String? ?? 'Untitled';
      final pageId = (row['pageid'] as num?)?.toInt();
      final snippet = (row['snippet'] as String? ?? '')
          .replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll('&quot;', '"')
          .replaceAll('&amp;', '&').trim();
      return MmsEbook(
        id: 'wikisource-$language-${pageId ?? title.hashCode}', title: title,
        author: 'Wikisource contributors', language: language, source: 'Wikisource',
        description: snippet, pageId: pageId,
      );
    }).where((book) => book.pageId != null).toList();
    final continuation = decoded is Map && decoded['continue'] is Map
        ? decoded['continue'] as Map : null;
    return MmsEbookCataloguePage(books: List.unmodifiable(books), hasMore: continuation != null || rows.length >= 30);
  }

  Future<String> _readWikisourceBook(MmsEbook book, String host, {void Function(double progress)? onProgress}) async {
    final chapterTitles = <String>[];
    var continuation = <String, String>{};
    var linkPagesFetched = 0;
    do {
      final linksUri = Uri.https(host, '/w/api.php', {
        'action': 'query', 'prop': 'links', 'pageids': '${book.pageId}',
        'plnamespace': '0', 'pllimit': 'max',
        'format': 'json', 'formatversion': '2', 'origin': '*',
        ...continuation,
      });
      final linksResponse = await _client.get(linksUri).timeout(const Duration(seconds: 30));
      if (linksResponse.statusCode != 200) throw HttpException('Could not read the book chapter list.');
      final linksJson = jsonDecode(utf8.decode(linksResponse.bodyBytes));
      final linkPages = linksJson is Map && linksJson['query'] is Map
          ? (linksJson['query'] as Map)['pages'] : null;
      final page = linkPages is List && linkPages.isNotEmpty && linkPages.first is Map
          ? linkPages.first as Map : null;
      final links = page?['links'];
      if (links is List) {
        chapterTitles.addAll(links.whereType<Map>().map((link) => link['title'])
            .whereType<String>().where((title) => title.startsWith('${book.title}/')));
      }
      final next = linksJson is Map && linksJson['continue'] is Map
          ? linksJson['continue'] as Map : null;
      continuation = next == null
          ? <String, String>{}
          : next.map((key, value) => MapEntry(key.toString(), value.toString()));
      linkPagesFetched++;
      // Guard against malformed continuation responses and unbounded editions.
      if (linkPagesFetched >= 100 || chapterTitles.length >= 4000) {
        continuation = <String, String>{};
      }
    } while (continuation.isNotEmpty);
    final titles = <String>[book.title, ...chapterTitles.toSet()];
    final extracts = <String, String>{};
    final batchCount = (titles.length / 40).ceil();
    var completedBatches = 0;
    for (var offset = 0; offset < titles.length; offset += 40) {
      final batch = titles.skip(offset).take(40).toList();
      final extractUri = Uri.https(host, '/w/api.php', {
        'action': 'query', 'prop': 'extracts', 'explaintext': '1',
        'exsectionformat': 'plain', 'titles': batch.join('|'),
        'format': 'json', 'formatversion': '2', 'origin': '*',
      });
      final response = await _client.get(extractUri).timeout(const Duration(seconds: 45));
      if (response.statusCode != 200) throw HttpException('Book chapter download failed.');
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final pages = decoded is Map && decoded['query'] is Map
          ? (decoded['query'] as Map)['pages'] : null;
      if (pages is List) {
        for (final row in pages.whereType<Map>()) {
          final title = row['title'] as String?;
          final extract = row['extract'] as String?;
          if (title != null && extract != null && extract.trim().isNotEmpty) {
            extracts[title] = extract.trim();
          }
        }
      }
      completedBatches++;
      onProgress?.call(completedBatches / batchCount);
    }
    final parts = titles.map((title) => extracts[title]).whereType<String>()
        .where((part) => part.length >= 40).toList();
    return parts.join('\n\n');
  }

  Future<MmsEbook> download(MmsEbook book, {void Function(double? progress)? onProgress}) async {
    final uri = book.downloadUrl == null ? null : Uri.tryParse(book.downloadUrl!);
    if (book.source == 'Project Gutenberg') {
      if (uri == null || uri.scheme != 'https' ||
          (uri.host != 'www.gutenberg.org' && uri.host != 'aleph.gutenberg.org')) {
        throw const FormatException('This is not a verified Gutenberg text download.');
      }
    } else if (book.source != 'Wikisource' || book.pageId == null) {
      throw const FormatException('This book has no supported in-app download.');
    }

    String text;
    if (book.source == 'Project Gutenberg') {
      final request = http.Request('GET', uri!)
        ..headers.addAll(const {'Accept': 'text/plain', 'User-Agent': 'MMS-Ebook-Reader/1.0'});
      final response = await _client.send(request).timeout(const Duration(seconds: 45));
      final finalUri = response.request?.url ?? uri!;
      if (response.statusCode != 200 || finalUri.scheme != 'https' ||
          (finalUri.host != 'www.gutenberg.org' && finalUri.host != 'aleph.gutenberg.org')) {
        throw HttpException('Book download failed or redirected outside the verified Gutenberg hosts.');
      }
      final total = response.contentLength;
      final bytes = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in response.stream.timeout(const Duration(seconds: 45))) {
        received += chunk.length;
        if (received > _maxBookBytes) {
          throw const FormatException('This book exceeds the 10 MB in-app download limit.');
        }
        bytes.add(chunk);
        onProgress?.call(total != null && total > 0 ? (received / total).clamp(0.0, 1.0) : null);
      }
      onProgress?.call(1.0);
      text = utf8.decode(bytes.takeBytes(), allowMalformed: true).replaceFirst(RegExp(r'^\uFEFF'), '');
    } else {
      final host = switch (book.language) {
        'bn' => 'bn.wikisource.org', 'hi' => 'hi.wikisource.org', _ => 'en.wikisource.org',
      };
      text = await _readWikisourceBook(book, host, onProgress: (progress) => onProgress?.call(progress));
      if (utf8.encode(text).length > _maxBookBytes) {
        throw const FormatException('This book exceeds the 10 MB in-app download limit.');
      }
    }
    onProgress?.call(1.0);
    text = text.trim();
    if (text.length < 80) throw const FormatException('This catalogue entry has no readable full-text edition.');
    final directory = await getApplicationDocumentsDirectory();
    final ebooks = Directory('${directory.path}/mms_ebooks');
    await ebooks.create(recursive: true);
    final safeName = book.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${ebooks.path}/$safeName.txt');
    await file.writeAsString(text, flush: true);
    final saved = book.copyWith(localPath: file.path);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final rows = raw == null ? <dynamic>[] : (jsonDecode(raw) as List<dynamic>);
    rows.removeWhere((row) => row is Map && row['id'] == saved.id);
    rows.insert(0, saved.toJson());
    await prefs.setString(_storageKey, jsonEncode(rows));
    return saved;
  }


  Future<void> deleteDownload(MmsEbook book) async {
    if (book.localPath == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final root = Directory('${directory.path}/mms_ebooks').absolute.path;
    final file = File(book.localPath!).absolute;
    if (!file.path.startsWith('$root${Platform.pathSeparator}')) {
      throw const FormatException('Refusing to delete a file outside MMS book storage.');
    }
    if (await file.exists()) await file.delete();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    decoded.removeWhere((row) => row is Map && row['id'] == book.id);
    await prefs.setString(_storageKey, jsonEncode(decoded));
  }

  Future<List<MmsEbook>> downloads() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return const [];
    final rows = jsonDecode(raw);
    if (rows is! List) return const [];
    final books = <MmsEbook>[];
    for (final row in rows.whereType<Map>()) {
      final book = MmsEbook.fromJson(Map<String, dynamic>.from(row));
      if (book.localPath == null) continue;
      final file = File(book.localPath!);
      final root = Directory('${(await getApplicationDocumentsDirectory()).path}/mms_ebooks');
      final canonicalRoot = root.absolute.path;
      final canonicalFile = file.absolute.path;
      if (canonicalFile.startsWith('$canonicalRoot${Platform.pathSeparator}') &&
          await file.exists() && await file.length() <= _maxBookBytes) {
        books.add(book);
      }
    }
    return books;
  }

  Future<String> readText(MmsEbook book) async {
    if (book.localPath == null) throw StateError('Download this book before reading.');
    final file = File(book.localPath!);
    final root = Directory('${(await getApplicationDocumentsDirectory()).path}/mms_ebooks');
    final canonicalRoot = root.absolute.path;
    final canonicalFile = file.absolute.path;
    if (!canonicalFile.startsWith('$canonicalRoot${Platform.pathSeparator}') ||
        !await file.exists() || await file.length() > _maxBookBytes) {
      throw const FormatException('The saved book file is invalid or outside MMS book storage.');
    }
    return file.readAsString();
  }

  void dispose() => _client.close();
}
