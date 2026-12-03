import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../audio/streaming_aggregator_repository.dart';
import '../audio/mms_playback_bridge.dart';
import '../audio/mms_downloads_bridge.dart';
import 'now_playing_screen.dart';

const _musicInk = Color(0xFFF9F8FF);
const _musicMuted = Color(0xFFDCE0FF);

class _MusicDestination {
  const _MusicDestination({required this.title, required this.subtitle, required this.url, required this.icon, required this.tag});
  final String title, subtitle, url, tag;
  final IconData icon;
}
const _musicDestinations = <_MusicDestination>[
  _MusicDestination(title: 'TuneFree', subtitle: 'Music discovery, albums, artists and playlists', url: 'https://tunefree.in/', icon: Icons.library_music_rounded, tag: 'MUSIC'),
  _MusicDestination(title: 'Freefy', subtitle: 'Listen through official embedded music players', url: 'https://freefy.app/', icon: Icons.headphones_rounded, tag: 'MUSIC'),
  _MusicDestination(title: 'Tune My Music', subtitle: 'Transfer or back up playlists between services', url: 'https://www.tunemymusic.com/', icon: Icons.playlist_add_rounded, tag: 'PLAYLIST TOOLS'),
  _MusicDestination(title: 'WatchnParty', subtitle: 'Create a synced YouTube listening room with friends', url: 'https://watchnparty.com/', icon: Icons.groups_rounded, tag: 'LISTEN TOGETHER'),
  _MusicDestination(title: 'Hirami', subtitle: 'Take a break with puzzle games', url: 'https://hirami.games/', icon: Icons.extension_rounded, tag: 'GAMES'),
  _MusicDestination(title: 'FLAC Downloader', subtitle: 'Open the third-party FLAC/MP3 download website', url: 'https://flacdownloader.com/', icon: Icons.download_for_offline_rounded, tag: 'EXTERNAL DOWNLOAD SITE'),
];

class _MmsWebDestinationScreen extends StatefulWidget {
  const _MmsWebDestinationScreen({required this.destination});
  final _MusicDestination destination;
  @override
  State<_MmsWebDestinationScreen> createState() => _MmsWebDestinationScreenState();
}
class _MmsWebDestinationScreenState extends State<_MmsWebDestinationScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (value) { if (mounted) setState(() => _progress = value); },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) setState(() => _failed = true);
        },
      ))
      ..loadRequest(Uri.parse(widget.destination.url));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF101326),
    appBar: AppBar(backgroundColor: const Color(0xFF171B38), foregroundColor: _musicInk,
      title: Text(widget.destination.title),
      actions: [IconButton(tooltip: 'Reload', onPressed: () {
        setState(() { _failed = false; _progress = 0; }); _controller.reload();
      }, icon: const Icon(Icons.refresh_rounded))]),
    body: Column(children: [
      if (_progress < 100 && !_failed) LinearProgressIndicator(value: _progress / 100,
        backgroundColor: Colors.white12, color: const Color(0xFF49B4FF)),
      Expanded(child: _failed
        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
            mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off_rounded, color: _musicMuted, size: 36),
              const SizedBox(height: 12),
              const Text('This service could not be loaded. Check your connection and retry.',
                textAlign: TextAlign.center, style: TextStyle(color: _musicInk)),
              const SizedBox(height: 12),
              FilledButton(onPressed: () { setState(() => _failed = false); _controller.reload(); },
                child: const Text('Retry')),
            ])))
        : WebViewWidget(controller: _controller)),
    ]),
  );
}
Widget _musicDestinationCard(BuildContext context, _MusicDestination destination) => InkWell(
  borderRadius: BorderRadius.circular(16),
  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => _MmsWebDestinationScreen(destination: destination))),
  child: Container(width: 250, padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.07),
      borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
    child: Row(children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(color: const Color(0xFF5963A8).withOpacity(.35),
          borderRadius: BorderRadius.circular(12)), child: Icon(destination.icon, color: _musicInk)),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(destination.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _musicInk, fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(destination.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _musicMuted, fontSize: 9, height: 1.3)),
        const SizedBox(height: 5),
        Text(destination.tag, style: const TextStyle(color: Color(0xFF8FCBFF),
          fontSize: 8, letterSpacing: .8, fontWeight: FontWeight.w800)),
      ])),
      const Icon(Icons.open_in_new_rounded, color: _musicMuted, size: 16),
    ]),
  ),
);


class MmsOnlineMusicScreen extends StatefulWidget {
  const MmsOnlineMusicScreen({super.key, this.initialQuery, this.autoPlayFirst = false});
  final String? initialQuery;
  final bool autoPlayFirst;
  @override
  State<MmsOnlineMusicScreen> createState() => _MmsOnlineMusicScreenState();
}

class _MmsOnlineMusicScreenState extends State<MmsOnlineMusicScreen> {
  final _query = TextEditingController();
  final _repository = StreamingAggregatorRepository();
  final _player = MmsPlaybackBridge();
  final _downloads = MmsDownloadsBridge();
  List<ProviderSearchResult> _results = const [];
  bool _loading = false;
  bool _flacOnly = false;
  int _searchGeneration = 0;
  String? _error;
  static const _playlistStorageKey = 'mms.library.playlists.v1';
  static const _favoritesKey = 'mms.music.favorites.v1';
  static const _historyKey = 'mms.music.recently_played.v1';
  String _libraryMode = 'browse';
  List<AggregatedTrack> _favorites = [];
  List<AggregatedTrack> _recentlyPlayed = [];

  static bool _meetsMinimumDuration(AggregatedTrack track) =>
      track.duration != null && track.duration!.inMilliseconds >= 60000;

  Map<String, dynamic> _trackData(AggregatedTrack track) => <String, dynamic>{
    'id': track.id, 'title': track.title, 'artist': track.artist,
    'album': track.album, 'provider': track.provider,
    'artworkUrl': track.artworkUrl, 'streamUrl': track.streamUrl,
    'durationMs': track.duration?.inMilliseconds ?? 0,
    'permalink': track.permalink, 'license': track.license,
  };

  AggregatedTrack? _trackFromData(dynamic value) {
    if (value is! Map) return null;
    final track = AggregatedTrack(
      id: value['id'] as String? ?? '',
      title: value['title'] as String? ?? 'Unknown track',
      artist: value['artist'] as String? ?? 'Unknown artist',
      album: value['album'] as String? ?? '',
      provider: value['provider'] as String? ?? '',
      artworkUrl: value['artworkUrl'] as String?,
      streamUrl: value['streamUrl'] as String?,
      duration: Duration(milliseconds: (value['durationMs'] as num?)?.toInt() ?? 0),
      permalink: value['permalink'] as String?,
      license: value['license'] as String?,
    );
    // Enforce the same one-minute minimum for persisted Favorites and History.
    return track.id.isNotEmpty && _meetsMinimumDuration(track) ? track : null;
  }

  Future<void> _loadSavedMusic() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<AggregatedTrack> read(String key) {
        final raw = prefs.getString(key);
        if (raw == null) return [];
        final decoded = jsonDecode(raw);
        if (decoded is! List) return [];
        return decoded.map(_trackFromData).whereType<AggregatedTrack>().toList();
      }
      if (!mounted) return;
      setState(() {
        _favorites = read(_favoritesKey);
        _recentlyPlayed = read(_historyKey);
      });
    } catch (_) {
      // A damaged saved collection must not prevent music discovery.
    }
  }

  Future<void> _saveCollection(String key, List<AggregatedTrack> tracks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(tracks.map(_trackData).toList()));
  }

  bool _isFavorite(AggregatedTrack track) => _favorites.any(
    (item) => item.provider == track.provider && item.id == track.id);

  Future<void> _toggleFavorite(AggregatedTrack track) async {
    if (!track.isPlayable || !_meetsMinimumDuration(track)) return;
    final next = List<AggregatedTrack>.from(_favorites);
    if (_isFavorite(track)) {
      next.removeWhere((item) => item.provider == track.provider && item.id == track.id);
    } else {
      next.insert(0, track);
    }
    setState(() => _favorites = next);
    try { await _saveCollection(_favoritesKey, next); } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not save Favorites on this device.')));
    }
  }

  Future<void> _recordRecentlyPlayed(AggregatedTrack track) async {
    if (!track.isPlayable || !_meetsMinimumDuration(track)) return;
    final next = <AggregatedTrack>[
      track,
      ..._recentlyPlayed.where((item) => !(item.provider == track.provider && item.id == track.id)),
    ].take(50).toList();
    if (mounted) setState(() => _recentlyPlayed = next);
    try { await _saveCollection(_historyKey, next); } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadSavedMusic();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _query.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _search(); });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _loadDiscovery(); });
    }
  }

  @override
  void dispose() {
    // Invalidate outstanding network responses before releasing the screen.
    _searchGeneration++;
    _query.dispose();
    _repository.dispose();
    super.dispose();
  }

  Future<void> _loadDiscovery() async {
    final generation = ++_searchGeneration;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _repository.discover();
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _results = result;
        _loading = false;
        _error = result.any((section) => section.tracks.any((track) => track.isPlayable && _meetsMinimumDuration(track)))
            ? null
            : 'Discover music is temporarily unavailable. Search for a song or artist instead.';
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() { _loading = false; _error = 'Discover music is temporarily unavailable. Search instead.'; });
    }
  }

  Future<void> _search() async {
    final q = _query.text.trim();
    final generation = ++_searchGeneration;
    if (q.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Type a song, artist or album to search.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repository.search(q, flacOnly: _flacOnly);
      // A slower older request must never replace the newest query's results.
      if (!mounted || generation != _searchGeneration) return;
      final hasTracks = result.any((provider) => provider.tracks.any((track) => track.isPlayable && _meetsMinimumDuration(track)));
      setState(() {
        _results = result;
        _loading = false;
        _error = hasTracks
            ? null
            : 'No playable full-length matches are available right now. Try another title or artist.';
      });
      if (widget.autoPlayFirst && mounted) {
        AggregatedTrack? firstPlayable;
        for (final provider in result) {
          for (final track in provider.tracks) {
            if (track.isPlayable) { firstPlayable = track; break; }
          }
          if (firstPlayable != null) break;
        }
        if (firstPlayable != null) await _play(firstPlayable);
      }
    } catch (error) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _loading = false;
        _error = 'Could not search right now. Please try again.';
      });
    }
  }

  Future<void> _play(AggregatedTrack track) async {
    final uri = track.streamUrl;
    if (uri == null || !track.isPlayable || !_meetsMinimumDuration(track)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('This provider supplies search information only, not an authorized playable stream.')));
      return;
    }
    try {
      final playable = _results
          .expand((provider) => provider.tracks)
          .where((item) => item.isPlayable && _meetsMinimumDuration(item))
          .toList();
      var index = playable.indexWhere((item) =>
          item.provider == track.provider && item.id == track.id);
      // Saved Favorites/History remain playable even after a new search replaces
      // the discovery results. Keep the selected saved track in the new queue.
      if (index < 0) {
        if (!track.isPlayable || !_meetsMinimumDuration(track)) {
          throw StateError('Track duration is unknown or below 60 seconds.');
        }
        playable.insert(0, track);
        index = 0;
      }
      await _player.setQueue(
        playable.map((item) => MmsTrack(
          uri: item.streamUrl!,
          title: item.title,
          artist: item.artist,
          album: item.album,
          duration: item.duration ?? Duration.zero,
          artworkUri: item.artworkUrl,
        )).toList(),
        startIndex: index,
      );
      await _recordRecentlyPlayed(track);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const NowPlayingScreen(),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Could not start this track. Try again.')));
    }
  }

  Future<void> _download(AggregatedTrack track) async {
    if (!track.isPlayable || !_meetsMinimumDuration(track) ||
        track.streamUrl == null || track.license == null) return;
    try {
      await _downloads.download(
        uri: track.streamUrl!,
        title: track.title,
        artist: track.artist,
        provider: track.provider,
        license: track.license!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Downloading “${track.title}”. Find it in My Library → Downloads.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Download is unavailable right now. Try again later.')));
    }
  }

  Future<void> _addToPlaylist(AggregatedTrack track) async {
    if (!track.isPlayable || !_meetsMinimumDuration(track) ||
        track.streamUrl == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistStorageKey);
      final decoded = raw == null ? <String, dynamic>{} : jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Saved playlists have an invalid format.');
      }
      final playlists = <String, dynamic>{
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is List)
            entry.key as String: List<dynamic>.from(entry.value as List),
      };
      if (playlists.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Create a playlist in My Library first.')));
        return;
      }
      final name = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Add to playlist'),
          children: playlists.keys.map((key) => SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, key),
            child: Text(key),
          )).toList(),
        ),
      );
      if (name == null || !mounted) return;
      final items = playlists[name] as List<dynamic>;
      final uri = track.streamUrl!;
      if (items.any((row) => row is Map && row['uri'] == uri)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('This song is already in the playlist.')));
        return;
      }
      items.add(<String, dynamic>{
        'uri': uri,
        'title': track.title,
        'artist': track.artist,
        'album': track.album,
        'durationMs': track.duration?.inMilliseconds ?? 0,
      });
      await prefs.setString(_playlistStorageKey, jsonEncode(playlists));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Added to $name.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Could not save this playlist. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _musicInk,
      elevation: 0,
      title: Text(_flacOnly ? 'FLAC DOWNLOADER' : 'ONLINE MUSIC', style: const TextStyle(
        fontSize: 13, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(colors: [Color(0xFF524E9B), Color(0xFF252D60)]),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('DISCOVER MUSIC', style: TextStyle(
              color: _musicInk, fontWeight: FontWeight.w800, letterSpacing: .8)),
            const SizedBox(height: 5),
            const Text('Guest mode · No Mms login required', style: TextStyle(color: _musicMuted, fontSize: 11)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(
                controller: _query,
                style: const TextStyle(color: _musicInk),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Song, artist or album',
                  hintStyle: const TextStyle(color: _musicMuted),
                  filled: true,
                  fillColor: Colors.white.withOpacity(.09),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                ),
              )),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _loading ? null : _search,
                icon: const Icon(Icons.search_rounded),
              ),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              FilterChip(
                selected: _flacOnly,
                label: const Text('Lossless FLAC only'),
                avatar: const Icon(Icons.high_quality_rounded, size: 16),
                onSelected: (value) {
                  setState(() => _flacOnly = value);
                  if (_query.text.trim().isNotEmpty) _search();
                },
                selectedColor: const Color(0xFF3B5687),
                labelStyle: const TextStyle(color: _musicInk, fontSize: 11),
                checkmarkColor: Colors.white,
              ),
            ]),
            Text(
              _flacOnly
                ? 'Searches Internet Archive for FLAC files with explicit reuse rights. Only licensed/public-domain items can be downloaded.'
                : 'Search music across available providers. YouTube Music is not used as a download source.',
              style: const TextStyle(color: _musicMuted, fontSize: 10, height: 1.4),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: const Text('For You'), selected: _libraryMode == 'browse',
            onSelected: (_) => setState(() => _libraryMode = 'browse')),
          ChoiceChip(label: Text('Favorites · ${_favorites.length}'), selected: _libraryMode == 'favorites',
            onSelected: (_) => setState(() => _libraryMode = 'favorites')),
          ChoiceChip(label: Text('Recently Played · ${_recentlyPlayed.length}'), selected: _libraryMode == 'recent',
            onSelected: (_) => setState(() => _libraryMode = 'recent')),
        ]),
        if (_libraryMode == 'favorites' || _libraryMode == 'recent') ...[
          const SizedBox(height: 14),
          Text(_libraryMode == 'favorites' ? 'YOUR FAVORITE SONGS' : 'RECENTLY PLAYED',
            style: const TextStyle(color: _musicInk, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .8)),
          const SizedBox(height: 8),
          ...(_libraryMode == 'favorites' ? _favorites : _recentlyPlayed).map((track) =>
            _SavedTrackTile(track: track, onPlay: () => _play(track),
              isFavorite: _isFavorite(track), onFavorite: () => _toggleFavorite(track))),
          if ((_libraryMode == 'favorites' ? _favorites : _recentlyPlayed).isEmpty)
            Padding(padding: const EdgeInsets.all(18), child: Text(
              _libraryMode == 'favorites' ? 'Tap the heart on a playable song to save it here.' : 'Songs you play will appear here.',
              style: const TextStyle(color: _musicMuted, fontSize: 12))),
        ],
        if (_libraryMode == 'browse') ...[
        const SizedBox(height: 8),
        const Text('MORE WAYS TO LISTEN', style: TextStyle(
          color: _musicInk, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .8)),
        const SizedBox(height: 9),
        SizedBox(height: 88, child: ListView.separated(
          scrollDirection: Axis.horizontal, itemCount: 2,
          separatorBuilder: (_, __) => const SizedBox(width: 9),
          itemBuilder: (context, index) => _musicDestinationCard(context, _musicDestinations[index]),
        )),
        const SizedBox(height: 8),
        const Text('PLAYLIST & SOCIAL TOOLS', style: TextStyle(
          color: _musicInk, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .7)),
        const SizedBox(height: 9),
        SizedBox(height: 88, child: ListView.separated(
          scrollDirection: Axis.horizontal, itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 9),
          itemBuilder: (context, index) => _musicDestinationCard(context, _musicDestinations[index + 2]),
        )),
        const SizedBox(height: 14),
        const Text('DOWNLOAD TOOLS', style: TextStyle(
          color: _musicInk, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .7)),
        const SizedBox(height: 9),
        SizedBox(height: 88, child: ListView.separated(
          scrollDirection: Axis.horizontal, itemCount: 1,
          separatorBuilder: (_, __) => const SizedBox(width: 9),
          itemBuilder: (context, index) => _musicDestinationCard(context, _musicDestinations[5]),
        )),
        const SizedBox(height: 14),
        if (_loading) const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: Color(0xFF49B4FF)),
        )),
        if (_error != null) Padding(
          padding: const EdgeInsets.all(12),
          child: Text(_error!, style: const TextStyle(color: _musicMuted, fontSize: 12)),
        ),
        ..._results.map((provider) => _ProviderSection(
          provider: provider,
          onPlay: _play,
          onAdd: _addToPlaylist,
          onDownload: _download,
          onFavorite: _toggleFavorite,
          isFavorite: _isFavorite,
        )),
        const SizedBox(height: 14),
        ],
        const Text(
          'Playback and offline downloads are available only when a source provides a compatible stream and suitable rights information. YouTube Music is streaming-only and is not used as a download source.',
          style: TextStyle(color: _musicMuted, fontSize: 10, height: 1.5),
        ),
      ],
    )),
  );
}

class _SavedTrackTile extends StatelessWidget {
  const _SavedTrackTile({required this.track, required this.onPlay, required this.isFavorite, required this.onFavorite});
  final AggregatedTrack track;
  final VoidCallback onPlay;
  final bool isFavorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 7),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.07),
      borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12)),
    child: ListTile(
      dense: true,
      leading: ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(
        width: 46, height: 46,
        child: track.artworkUrl == null ? _trackArtworkFallback() :
          Image.network(track.artworkUrl!, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _trackArtworkFallback()))),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: _musicInk, fontWeight: FontWeight.w700, fontSize: 12)),
      subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: _musicMuted, fontSize: 10)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
          onPressed: onFavorite, icon: Icon(isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFavorite ? const Color(0xFFFF7FA8) : _musicMuted)),
        IconButton(tooltip: 'Play', onPressed: track.isPlayable ? onPlay : null,
          icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF49B4FF))),
      ]),
    ),
  );
}

Widget _trackArtworkFallback() => DecoratedBox(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF5D5AA5), Color(0xFF263C70), Color(0xFF171C3C)],
    ),
  ),
  child: const Center(child: Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 23)),
);

class _ProviderSection extends StatelessWidget {
  const _ProviderSection({required this.provider, required this.onPlay, required this.onAdd, required this.onDownload, required this.onFavorite, required this.isFavorite});
  final ProviderSearchResult provider;
  final ValueChanged<AggregatedTrack> onPlay;
  final ValueChanged<AggregatedTrack> onAdd;
  final ValueChanged<AggregatedTrack> onDownload;
  final ValueChanged<AggregatedTrack> onFavorite;
  final bool Function(AggregatedTrack) isFavorite;

  @override
  Widget build(BuildContext context) {
    final playableTracks = provider.tracks.where((track) => track.isPlayable &&
        track.duration != null && track.duration!.inMilliseconds >= 60000).toList();
    if (playableTracks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(
            provider.sectionTitle ?? (provider.provider == 'Audius' ? 'Independent Artists' : 'Open Audio Library'),
            style: const TextStyle(color: _musicInk, fontWeight: FontWeight.w800, fontSize: 14))),
  
        ]),

        SizedBox(
          height: 174,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: playableTracks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final track = playableTracks[index];
              return SizedBox(
                width: 132,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onPlay(track),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox.expand(child: track.artworkUrl != null
                          ? Image.network(track.artworkUrl!, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _trackArtworkFallback())
                          : _trackArtworkFallback()),
                      )),
                      const SizedBox(height: 7),
                      Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _musicInk, fontSize: 11, fontWeight: FontWeight.w700)),
                      Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _musicMuted, fontSize: 9)),
                      const SizedBox(height: 3),
                      const Row(children: [Icon(Icons.play_circle_fill_rounded, size: 15, color: Color(0xFF49B4FF)),
                        SizedBox(width: 4), Text('Play', style: TextStyle(color: _musicMuted, fontSize: 9))]),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

/* LEGACY_PROVIDER_TRACK_LIST_REMOVED
        ...provider.tracks.map((track) => Container(
          margin: const EdgeInsets.only(top: 7),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: ListTile(
            dense: true,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 48,
                height: 48,
                child: track.artworkUrl != null
                  ? Image.network(
                      track.artworkUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _trackArtworkFallback(),
                    )
                  : _trackArtworkFallback(),
              ),
            ),
            title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _musicInk, fontSize: 12, fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${track.artist}${track.isPlayable ? ' · Open licence' : ' · Information only'}',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _musicMuted, fontSize: 10)),
            trailing: track.isPlayable
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: isFavorite(track) ? 'Remove from Favorites' : 'Add to Favorites',
                      onPressed: () => onFavorite(track),
                      icon: Icon(isFavorite(track) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: isFavorite(track) ? const Color(0xFFFF7FA8) : _musicMuted),
                    ),
                    IconButton(
                      tooltip: 'Add to playlist',
                      onPressed: () => onAdd(track),
                      icon: const Icon(Icons.playlist_add_rounded, color: _musicMuted),
                    ),
                    IconButton(
                      tooltip: 'Download for offline',
                      onPressed: () => onDownload(track),
                      icon: const Icon(Icons.download_rounded, color: _musicMuted),
                    ),
                    IconButton(
                      tooltip: 'Play',
                      onPressed: () => onPlay(track),
                      icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF49B4FF)),
                    ),
                  ])
                : const Icon(Icons.info_outline_rounded, color: _musicMuted),
          ),
        )),
*/
