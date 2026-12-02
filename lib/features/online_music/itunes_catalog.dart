import 'dart:convert';
import 'package:http/http.dart' as http;

class OnlineTrack {
  const OnlineTrack({required this.id, required this.title, required this.artist, required this.album, required this.artworkUrl, this.previewUrl});
  final String id, title, artist, album, artworkUrl;
  final String? previewUrl;
  factory OnlineTrack.fromJson(Map<String, dynamic> j) {
    final art = (j['artworkUrl100'] ?? '').toString();
    return OnlineTrack(
      id: (j['trackId'] ?? j['collectionId'] ?? '').toString(),
      title: (j['trackName'] ?? j['collectionName'] ?? 'Unknown title').toString(),
      artist: (j['artistName'] ?? 'Unknown artist').toString(),
      album: (j['collectionName'] ?? '').toString(),
      artworkUrl: art.isEmpty ? '' : art.replaceAll('100x100bb', '600x600bb'),
      previewUrl: (j['previewUrl'] is String && (j['previewUrl'] as String).startsWith('https://')) ? j['previewUrl'] as String : null,
    );
  }
}

class ItunesCatalog {
  final http.Client _client = http.Client();
  Future<List<OnlineTrack>> discover() async {
    const terms = ['top hits', 'pop music', 'rock classics', 'relaxing music'];
    final all = <OnlineTrack>[];
    for (final term in terms) {
      all.addAll(await _request(term));
    }
    final seen = <String>{};
    return all.where((t) => t.id.isNotEmpty && t.previewUrl != null && seen.add(t.id)).take(60).toList();
  }
  Future<List<OnlineTrack>> search(String term) => _request(term);
  Future<List<OnlineTrack>> _request(String term) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': term, 'media': 'music', 'entity': 'song', 'limit': '25', 'country': 'NP',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Catalog request failed');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final rows = (body['results'] as List<dynamic>? ?? const []);
    return rows.whereType<Map<String, dynamic>>().map(OnlineTrack.fromJson).toList();
  }
  void dispose() => _client.close();
}
