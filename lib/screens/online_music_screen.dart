import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/streaming_aggregator_repository.dart';
import '../audio/cube_playback_bridge.dart';
import 'mms_fullscreen_player_screen.dart';

const _musicInk = Color(0xFFF9F8FF);
const _musicMuted = Color(0xFFDCE0FF);

class CubeOnlineMusicScreen extends StatefulWidget {
  const CubeOnlineMusicScreen({super.key});
  @override
  State<CubeOnlineMusicScreen> createState() => _CubeOnlineMusicScreenState();
}

class _CubeOnlineMusicScreenState extends State<CubeOnlineMusicScreen> {
  final _query = TextEditingController();
  final _repository = StreamingAggregatorRepository();
  final _player = CubePlaybackBridge();
  List<ProviderSearchResult> _results = const [];
  bool _loading = false;
  int _searchGeneration = 0;
  String? _error;
  List<AggregatedTrack> _discoveryTracks = const [];
  bool _discoveryLoading = true;
  static const _playlistStorageKey = 'cube.library.playlists.v1';

  @override
  void dispose() {
    // Invalidate outstanding network responses before releasing the screen.
    _searchGeneration++;
    _query.dispose();
    _repository.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadDiscovery();
  }

  Future<void> _loadDiscovery() async {
    try {
      final result = await _repository.discoverTrending();
      if (!mounted) return;
      setState(() {
        _discoveryTracks = result.tracks;
        _discoveryLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _discoveryLoading = false);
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
      final result = await _repository.search(q);
      // A slower older request must never replace the newest query's results.
      if (!mounted || generation != _searchGeneration) return;
      final hasTracks = result.any((provider) => provider.tracks.isNotEmpty);
      setState(() {
        _results = result;
        _loading = false;
        _error = hasTracks ? null : 'No matching playable catalogue items are available right now.';
      });
    } catch (error) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _loading = false;
        _error = 'Online music is temporarily unavailable. Please try again.';
      });
    }
  }

  Future<void> _play(AggregatedTrack track) async {
    final uri = track.streamUrl;
    if (uri == null || !track.isPlayable) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('This track is not available for playback.')));
      return;
    }
    try {
      // Trending cards are loaded independently from search results. Resolve
      // the selected track against both collections so Browse can actually play.
      final searchQueue = selectPlayableQueue(
        track, _results.expand((provider) => provider.tracks));
      final selection = searchQueue ??
          selectPlayableQueue(track, _discoveryTracks);
      if (selection == null) {
        throw StateError('This track is no longer available in the active catalogue.');
      }
      await _player.setQueue(
        selection.tracks.map((item) => CubeTrack(
          uri: item.streamUrl!,
          title: item.title,
          artist: item.artist,
          album: item.album,
          duration: item.duration ?? Duration.zero,
        )).toList(),
        startIndex: selection.startIndex,
      );
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => const MmsFullscreenPlayerScreen(),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start this track. Please try again.')));
    }
  }

  Future<void> _addToPlaylist(AggregatedTrack track) async {
    if (!track.isPlayable || track.streamUrl == null) return;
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
        content: Text('Could not save this playlist: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final searching = _query.text.trim().isNotEmpty;
    final searchTracks = _results
        .expand((provider) => provider.tracks)
        .toList()
      ..sort((a, b) => (b.isPlayable ? 1 : 0).compareTo(a.isPlayable ? 1 : 0));

    return Scaffold(
      backgroundColor: const Color(0xFF11172F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: _musicInk,
        elevation: 0,
        title: const Text('ONLINE MUSIC', style: TextStyle(
          fontSize: 13, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF474C8F), Color(0xFF212B58), Color(0xFF182541)],
                ),
                border: Border.all(color: Colors.white.withOpacity(.20)),
                boxShadow: const [
                  BoxShadow(color: Color(0x332F4B9A), blurRadius: 24, offset: Offset(0, 10)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MUSIC FOR YOUR MOMENT', style: TextStyle(
                    color: Color(0xFFC8D7FF), fontSize: 10,
                    letterSpacing: 1.7, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  const Text('Discover something new.', style: TextStyle(
                    color: _musicInk, fontSize: 22, height: 1.15,
                    fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Explore free-to-listen independent music.', style: TextStyle(
                    color: _musicMuted, fontSize: 11)),
                  const SizedBox(height: 15),
                  Row(children: [
                    Expanded(child: TextField(
                      controller: _query,
                      style: const TextStyle(color: _musicInk, fontSize: 13),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        hintText: 'Songs, artists or albums',
                        hintStyle: const TextStyle(color: _musicMuted, fontSize: 12),
                        prefixIcon: const Icon(Icons.search_rounded, color: _musicMuted),
                        filled: true,
                        fillColor: Colors.white.withOpacity(.10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    )),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Search music',
                      onPressed: _loading ? null : _search,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('Bengali', 'Bengali'),
                ('Hindi', 'Hindi'),
                ('English', 'English'),
                ('Instrumental', 'Instrumental'),
                ('Electronic', 'Electronic'),
              ].map((item) => ActionChip(
                label: Text(item.$1),
                onPressed: _loading ? null : () {
                  _query.text = item.$2;
                  _search();
                },
                backgroundColor: const Color(0x332F4B9A),
                side: BorderSide(color: Colors.white.withOpacity(.16)),
                labelStyle: const TextStyle(color: _musicInk, fontSize: 11),
              )).toList(),
            ),
            const SizedBox(height: 24),
            if (searching) ...[
              Row(children: [
                const Expanded(child: Text('SEARCH RESULTS', style: TextStyle(
                  color: _musicInk, fontWeight: FontWeight.w800,
                  fontSize: 12, letterSpacing: 1.1))),
                if (_loading) const SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF70C4FF))),
              ]),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: _EmptyMusicState(message: _error!)),
              ...searchTracks.map((track) => _MusicTrackRow(
                track: track,
                onPlay: () => _play(track),
                onAdd: track.isPlayable ? () => _addToPlaylist(track) : null,
              )),
              if (!_loading && _error == null && searchTracks.isEmpty)
                const _EmptyMusicState(message: 'No matching tracks are available.'),
            ] else ...[
              Row(children: [
                const Expanded(child: Text('TRENDING THIS WEEK', style: TextStyle(
                  color: _musicInk, fontWeight: FontWeight.w800,
                  fontSize: 12, letterSpacing: 1.1))),
                const Text('LIVE CATALOGUE', style: TextStyle(
                  color: Color(0xFF8FD3FF), fontSize: 9,
                  letterSpacing: 1.1, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 13),
              if (_discoveryLoading)
                const SizedBox(
                  height: 190,
                  child: Center(child: CircularProgressIndicator(
                    strokeWidth: 2, color: Color(0xFF70C4FF))),
                )
              else if (_discoveryTracks.isEmpty)
                const _EmptyMusicState(
                  message: 'The music catalogue is unavailable right now. Connect to the internet and try again.'),
              if (_discoveryTracks.isNotEmpty)
                SizedBox(
                  height: 226,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _discoveryTracks.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final track = _discoveryTracks[index];
                      return _TrendingMusicCard(
                        track: track,
                        onPlay: () => _play(track),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 23),
              const Text('LISTEN YOUR WAY', style: TextStyle(
                color: _musicInk, fontWeight: FontWeight.w800,
                fontSize: 12, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              const _BrowseHint(
                icon: Icons.headphones_rounded,
                title: 'Independent artists',
                subtitle: 'Discover tracks shared by creators on the open music catalogue.'),
              const SizedBox(height: 9),
              const _BrowseHint(
                icon: Icons.verified_user_outlined,
                title: 'Playback checked',
                subtitle: 'Play is enabled only when the track has an accepted stream and license.'),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrendingMusicCard extends StatelessWidget {
  const _TrendingMusicCard({required this.track, required this.onPlay});
  final AggregatedTrack track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 148,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(children: [
            _MusicArtwork(url: track.artworkUrl, size: 148),
            Positioned(
              right: 8, bottom: 8,
              child: Material(
                color: track.isPlayable ? const Color(0xFF8C74FF) : Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: track.isPlayable ? 'Play track' : 'Not available',
                  onPressed: track.isPlayable ? onPlay : null,
                  icon: Icon(track.isPlayable ? Icons.play_arrow_rounded : Icons.lock_outline_rounded,
                    color: Colors.white, size: 24),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _musicInk, fontSize: 11, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _musicMuted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _MusicTrackRow extends StatelessWidget {
  const _MusicTrackRow({required this.track, required this.onPlay, this.onAdd});
  final AggregatedTrack track;
  final VoidCallback onPlay;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.065),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(.10)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        leading: _MusicArtwork(url: track.artworkUrl, size: 48, radius: 11),
        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _musicInk, fontSize: 12, fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${track.artist} · ${track.isPlayable ? 'Available' : 'Unavailable'}',
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _musicMuted, fontSize: 10)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onAdd != null)
              IconButton(
                tooltip: 'Add to playlist',
                onPressed: onAdd,
                icon: const Icon(Icons.playlist_add_rounded, color: _musicMuted, size: 20)),
            IconButton(
              tooltip: track.isPlayable ? 'Play' : 'Unavailable',
              onPressed: track.isPlayable ? onPlay : null,
              icon: Icon(track.isPlayable ? Icons.play_circle_fill_rounded : Icons.block_rounded,
                color: track.isPlayable ? const Color(0xFF78C8FF) : _musicMuted, size: 23)),
          ],
        ),
      ),
    );
  }
}

class _MusicArtwork extends StatelessWidget {
  const _MusicArtwork({required this.url, required this.size, this.radius = 16});
  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url ?? '');
    final valid = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: valid
            ? Image.network(
                uri.toString(),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Container(
    color: const Color(0xFF2C3769),
    alignment: Alignment.center,
    child: const Icon(Icons.music_note_rounded, color: Color(0xFFBEC9FF)),
  );
}

class _BrowseHint extends StatelessWidget {
  const _BrowseHint({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.055),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withOpacity(.08)),
    ),
    child: Row(children: [
      Icon(icon, color: const Color(0xFF9DCEFF), size: 20),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: _musicInk, fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _musicMuted, fontSize: 10, height: 1.35)),
      ])),
    ]),
  );
}

class _EmptyMusicState extends StatelessWidget {
  const _EmptyMusicState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.05),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(.08)),
    ),
    child: Text(message, style: const TextStyle(color: _musicMuted, fontSize: 11, height: 1.5)),
  );
}
