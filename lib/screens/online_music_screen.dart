import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/streaming_aggregator_repository.dart';
import '../audio/mms_playback_bridge.dart';
import '../audio/mms_downloads_bridge.dart';
import 'now_playing_screen.dart';

const _musicInk = Color(0xFFF9F8FF);
const _musicMuted = Color(0xFFDCE0FF);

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

  @override
  void initState() {
    super.initState();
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
        _error = result.any((section) => section.tracks.isNotEmpty)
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
      final hasTracks = result.any((provider) => provider.tracks.isNotEmpty);
      setState(() {
        _results = result;
        _loading = false;
        _error = hasTracks
            ? null
            : 'No results found from the available providers. Try another search.';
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
    if (uri == null || !track.isPlayable) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('This provider supplies search information only, not an authorized playable stream.')));
      return;
    }
    try {
      final playable = _results
          .expand((provider) => provider.tracks)
          .where((item) => item.isPlayable)
          .toList();
      final index = playable.indexWhere((item) =>
          item.provider == track.provider && item.id == track.id);
      if (index < 0) {
        throw StateError('This track is no longer in the active search results.');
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
    if (!track.isPlayable || track.streamUrl == null || track.license == null) return;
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
        )),
        const SizedBox(height: 14),
        const Text(
          'Playback and offline downloads are available only when a source provides a compatible stream and suitable rights information. YouTube Music is streaming-only and is not used as a download source.',
          style: TextStyle(color: _musicMuted, fontSize: 10, height: 1.5),
        ),
      ],
    )),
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
  const _ProviderSection({required this.provider, required this.onPlay, required this.onAdd, required this.onDownload});
  final ProviderSearchResult provider;
  final ValueChanged<AggregatedTrack> onPlay;
  final ValueChanged<AggregatedTrack> onAdd;
  final ValueChanged<AggregatedTrack> onDownload;

  @override
  Widget build(BuildContext context) {
    if (provider.tracks.isEmpty && provider.error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(
            provider.provider == 'Audius'
                ? 'Independent Artists'
                : provider.provider == 'JioSaavn'
                    ? 'JioSaavn Catalogue · Details Only'
                    : 'Open Audio Library',
            style: const TextStyle(color: _musicInk, fontWeight: FontWeight.w800, fontSize: 14))),
          if (provider.error != null) const Text('Temporarily unavailable', style: TextStyle(color: _musicMuted, fontSize: 10)),
        ]),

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
              track.artist + (track.isPlayable
                  ? ' · Open licence'
                  : provider.provider == 'JioSaavn'
                      ? ' · Catalogue information only'
                      : ' · Information only'),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _musicMuted, fontSize: 10)),
            trailing: track.isPlayable
                ? Row(mainAxisSize: MainAxisSize.min, children: [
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
      ]),
    );
  }
}
