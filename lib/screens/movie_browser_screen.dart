import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

const _ink = Color(0xFFF8F7FF);
const _muted = Color(0xFFD4D8F2);
const _accent = Color(0xFF9FEAFF);
// Supply an app-owned key at build time with --dart-define=TMDB_API_KEY=...
const _tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');

class _Movie {
  const _Movie({required this.id, required this.title, this.year, this.description = '', this.creator = '', this.posterUrl, this.fromTmdb = false});
  final String id, title, description, creator;
  final String? year, posterUrl;
  final bool fromTmdb;
  String get poster => posterUrl ?? 'https://archive.org/services/img/$id';
  factory _Movie.fromJson(Map<String, dynamic> row) => _Movie(
    id: (row['identifier'] ?? '').toString(),
    title: (row['title'] ?? row['identifier'] ?? 'Untitled').toString().replaceAll(RegExp(r'\s+'), ' ').trim(),
    year: row['year']?.toString(),
    description: (row['description'] ?? '').toString(),
    creator: (row['creator'] ?? '').toString(),
  );
  factory _Movie.fromTmdb(Map<String, dynamic> row) => _Movie(
    id: (row['id'] ?? '').toString(), title: (row['title'] ?? 'Untitled').toString(),
    year: (row['release_date'] ?? '').toString().split('-').first,
    description: (row['overview'] ?? '').toString(),
    posterUrl: row['poster_path'] == null ? null : 'https://image.tmdb.org/t/p/w500' + row['poster_path'].toString(), fromTmdb: true,
  );
}

class MovieBrowserScreen extends StatefulWidget {
  const MovieBrowserScreen({super.key});
  @override
  State<MovieBrowserScreen> createState() => _MovieBrowserScreenState();
}

class _MovieBrowserScreenState extends State<MovieBrowserScreen> {
  final _search = TextEditingController();
  List<_Movie> _movies = [];
  bool _loading = true;
  String? _error;
  String _category = 'Popular';
  int _generation = 0;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() { _loading = true; _error = null; });
    try {
      final term = _search.text.trim();
      List<_Movie> docs;
      if (_tmdbApiKey.isNotEmpty && _category != 'Classic' && _category != 'Recently added') {
        final endpoint = term.isNotEmpty ? '/search/movie' : switch (_category) {
          'Trending' => '/trending/movie/day', 'Top rated' => '/movie/top_rated',
          'Upcoming' => '/movie/upcoming', 'Now playing' => '/movie/now_playing',
          _ => '/movie/popular',
        };
        final params = <String, String>{'api_key': _tmdbApiKey, 'page': '1'};
        if (term.isNotEmpty) params['query'] = term;
        final response = await http.get(Uri.https('api.themoviedb.org', '/3' + endpoint, params)).timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) throw Exception('TMDB catalogue HTTP ' + response.statusCode.toString());
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        docs = (data['results'] as List? ?? []).whereType<Map>()
          .map((e) => _Movie.fromTmdb(Map<String, dynamic>.from(e))).where((e) => e.id.isNotEmpty).toList();
      } else {
        final safeTerm = term.replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), ' ').trim();
        final base = _category == 'Classic' ? 'mediatype:movies AND year:[1900 TO 1969]' : 'mediatype:movies';
        final q = safeTerm.isEmpty ? base : base + ' AND "' + safeTerm + '"';
        final uri = Uri.https('archive.org', '/advancedsearch.php', {
          'q': q, 'fl[]': ['identifier', 'title', 'year', 'description', 'creator'],
          'sort[]': _category == 'Recently added' ? 'publicdate desc' : 'downloads desc',
          'rows': '36', 'page': '1', 'output': 'json',
        });
        final response = await http.get(uri).timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) throw Exception('Catalogue HTTP ' + response.statusCode.toString());
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        docs = (data['response']?['docs'] as List? ?? []).whereType<Map>()
          .map((e) => _Movie.fromJson(Map<String, dynamic>.from(e))).where((e) => e.id.isNotEmpty).toList();
      }
      if (!mounted || generation != _generation) return;
      setState(() { _movies = docs; _loading = false; });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: const Color(0xB8182044), foregroundColor: _ink, elevation: 0,
      title: const Text('MOVIES', style: TextStyle(fontSize: 14, letterSpacing: 2, fontWeight: FontWeight.w900)),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: RefreshIndicator(
      color: _accent, onRefresh: _load,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), slivers: [
        SliverToBoxAdapter(child: _hero()),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _search, onSubmitted: (_) => _load(),
            style: const TextStyle(color: _ink, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search movies...', hintStyle: const TextStyle(color: _muted, fontSize: 12),
              prefixIcon: const Icon(Icons.search, color: _accent),
              suffixIcon: IconButton(onPressed: _load, icon: const Icon(Icons.arrow_forward, color: _accent)),
              filled: true, fillColor: const Color(0x55242B53),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
            ),
          ),
        )),
        SliverToBoxAdapter(child: SizedBox(height: 46, child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal,
          children: ['Trending', 'Popular', 'Top rated', 'Upcoming', 'Now playing', 'Classic', 'Recently added'].map((label) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label), selected: _category == label,
              onSelected: (_) { setState(() => _category = label); _load(); },
              selectedColor: const Color(0xFF59659B), backgroundColor: const Color(0x55242B53),
              labelStyle: TextStyle(color: _category == label ? Colors.white : _muted, fontSize: 11),
              side: BorderSide(color: Colors.white.withOpacity(.12)),
            ),
          )).toList(),
        ))),
        if (_loading) const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: _accent)))
        else if (_error != null) SliverFillRemaining(hasScrollBody: false, child: Center(child: Padding(
          padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, color: _muted, size: 38),
            const SizedBox(height: 10),
            const Text('Movie catalogue unavailable', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
          ]),
        )))
        else if (_movies.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('No movies found', style: TextStyle(color: _muted))))
        else ...[
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Row(children: [
              const Text('DISCOVER MOVIES', style: TextStyle(color: _ink, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
              const Spacer(), Text(_movies.length.toString() + ' titles', style: const TextStyle(color: _muted, fontSize: 10)),
            ]),
          )),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate((context, i) => _card(_movies[i]), childCount: _movies.length),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 11, mainAxisSpacing: 18, childAspectRatio: .52),
            ),
          ),
        ],
      ]),
    ),
  );

  Widget _hero() {
    final movie = _movies.isEmpty ? null : _movies.first;
    return Container(
      height: 224, margin: const EdgeInsets.fromLTRB(16, 12, 16, 16), clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF484B83), Color(0xFF171D40), Color(0xFF11172E)]),
        border: Border.all(color: Colors.white.withOpacity(.16)),
      ),
      child: Stack(fit: StackFit.expand, children: [
        if (movie != null) Image.network(movie.poster, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Colors.black.withOpacity(.04), const Color(0xF0101631)]))),
        Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
          const Row(children: [Icon(Icons.local_movies, color: _accent, size: 17), SizedBox(width: 7), Text('MMS CINEMA', style: TextStyle(color: _accent, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900))]),
          const SizedBox(height: 10),
          Text(movie?.title ?? 'Your cinema universe', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 24, height: 1.05, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('Discover films and watch supported titles inside MMS.', style: TextStyle(color: _muted, fontSize: 11)),
        ])),
      ]),
    );
  }

  Widget _card(_Movie movie) => InkWell(
    borderRadius: BorderRadius.circular(13),
    onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _MovieDetails(movie: movie))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Container(
        width: double.infinity, clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: const Color(0xFF252B50), borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white.withOpacity(.13))),
        child: Stack(fit: StackFit.expand, children: [
          Image.network(movie.poster, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.movie, color: _accent, size: 30))),
          const Positioned(right: 6, top: 6, child: Icon(Icons.play_circle_outline, color: Colors.white, size: 22)),
        ]),
      )),
      const SizedBox(height: 7),
      Text(movie.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 10, height: 1.25, fontWeight: FontWeight.w700)),
      if (movie.year != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(movie.year!, style: const TextStyle(color: _muted, fontSize: 9))),
    ]),
  );
}

class _MovieDetails extends StatefulWidget {
  const _MovieDetails({required this.movie});
  final _Movie movie;
  @override
  State<_MovieDetails> createState() => _MovieDetailsState();
}

class _MovieDetailsState extends State<_MovieDetails> {
  bool _loading = true;
  String? _error, _streamUrl, _rights;
  String _description = '';

  @override
  void initState() { super.initState(); _metadata(); }

  Future<void> _metadata() async {
    try {
      if (widget.movie.fromTmdb) {
        final response = await http.get(Uri.https('api.themoviedb.org', '/3/movie/' + widget.movie.id, {'api_key': _tmdbApiKey})).timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) throw Exception('Movie details HTTP ' + response.statusCode.toString());
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() { _description = (data['overview'] ?? widget.movie.description).toString(); _rights = 'Catalogue metadata by TMDB; streaming provider not configured.'; _loading = false; });
        return;
      }
      final response = await http.get(Uri.https('archive.org', '/metadata/' + widget.movie.id)).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) throw Exception('Movie metadata unavailable');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final meta = Map<String, dynamic>.from(data['metadata'] as Map? ?? {});
      final rights = (meta['licenseurl'] ?? meta['rights'] ?? '').toString();
      final files = (data['files'] as List? ?? []).whereType<Map>().where((f) {
        final name = (f['name'] ?? '').toString().toLowerCase();
        return (name.endsWith('.mp4') || name.endsWith('.webm') || name.endsWith('.ogv')) && !name.contains('_thumb');
      }).toList()
        ..sort((a, b) => ((a['name'] ?? '').toString().endsWith('.mp4') ? 0 : 1).compareTo((b['name'] ?? '').toString().endsWith('.mp4') ? 0 : 1));
      final open = rights.contains('creativecommons.org/licenses/') || rights.contains('creativecommons.org/publicdomain/') || rights.contains('creativecommons.org/zero/') || rights.toLowerCase().contains('public domain');
      if (!mounted) return;
      setState(() {
        _rights = rights.isEmpty ? 'No explicit open licence listed' : rights;
        _description = (meta['description'] ?? widget.movie.description).toString();
        if (open && files.isNotEmpty) {
          _streamUrl = 'https://archive.org/download/' + widget.movie.id + '/' + Uri.encodeComponent((files.first['name'] ?? '').toString());
        }
        _loading = false;
      });
    } catch (e) { if (mounted) setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(backgroundColor: const Color(0xB8182044), foregroundColor: Colors.white, title: const Text('MOVIE DETAILS', style: TextStyle(fontSize: 12, letterSpacing: 1.5))),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(aspectRatio: 16/9, child: Image.network(widget.movie.poster, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF242B50))))),
      const SizedBox(height: 18),
      Text(widget.movie.title, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      Text([if (widget.movie.year != null) widget.movie.year!, if (widget.movie.creator.isNotEmpty) widget.movie.creator].join(' · '), style: const TextStyle(color: _muted, fontSize: 11)),
      const SizedBox(height: 18),
      const Text('ABOUT THIS FILM', style: TextStyle(color: _accent, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
      const SizedBox(height: 7),
      Text(_description.isEmpty ? 'No description available.' : _description, style: const TextStyle(color: _muted, fontSize: 12, height: 1.5)),
      const SizedBox(height: 18),
      if (_loading) const Center(child: CircularProgressIndicator(color: _accent)),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)),
      if (!_loading && _streamUrl != null)
        FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _MmsVideoPlayer(title: widget.movie.title, url: _streamUrl!))), icon: const Icon(Icons.play_arrow), label: const Text('Play inside MMS')),
      if (!_loading && _streamUrl == null)
        Text(widget.movie.fromTmdb ? 'Movie discovery and details are available. A licensed in-app playback provider has not been configured for this title.' : 'No compatible video file with a clearly listed open licence was found. MMS will not launch another app or play an unverified stream.', style: const TextStyle(color: _muted, fontSize: 11, height: 1.5)),
      if (_rights != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Rights: ' + _rights!, style: const TextStyle(color: _muted, fontSize: 9))),
    ]),
  );
}

class _MmsVideoPlayer extends StatefulWidget {
  const _MmsVideoPlayer({required this.title, required this.url});
  final String title, url;
  @override
  State<_MmsVideoPlayer> createState() => _MmsVideoPlayerState();
}

class _MmsVideoPlayerState extends State<_MmsVideoPlayer> {
  late final VideoPlayerController _video;
  String? _error;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _video.initialize().then((_) { if (mounted) { setState(() => _ready = true); _video.play(); } })
      .catchError((Object e) { if (mounted) setState(() => _error = e.toString()); });
  }
  @override
  void dispose() { _video.dispose(); super.dispose(); }
  String _clock(Duration d) => d.inMinutes.remainder(60).toString().padLeft(2, '0') + ':' + d.inSeconds.remainder(60).toString().padLeft(2, '0');
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
    body: Center(child: _error != null
      ? Padding(padding: const EdgeInsets.all(24), child: Text('Could not play video inside MMS. ' + _error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)))
      : !_ready ? const CircularProgressIndicator(color: _accent)
      : AspectRatio(aspectRatio: _video.value.aspectRatio > 0 ? _video.value.aspectRatio : 16/9,
        child: Stack(alignment: Alignment.bottomCenter, children: [
          VideoPlayer(_video),
          Container(color: Colors.black.withOpacity(.55), padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              VideoProgressIndicator(_video, allowScrubbing: true, colors: const VideoProgressColors(playedColor: _accent, bufferedColor: Colors.white38, backgroundColor: Colors.white24)),
              Row(children: [
                Text(_clock(_video.value.position), style: const TextStyle(color: Colors.white, fontSize: 10)),
                const Spacer(),
                IconButton(onPressed: () => _video.value.isPlaying ? _video.pause() : _video.play(), icon: Icon(_video.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white)),
                const Spacer(),
                Text(_clock(_video.value.duration), style: const TextStyle(color: Colors.white, fontSize: 10)),
              ]),
            ]),
          ),
        ]),
      )),
  );
}
