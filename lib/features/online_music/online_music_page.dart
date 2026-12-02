import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mms/features/online_music/itunes_catalog.dart';

class OnlineMusicPage extends StatefulWidget {
  const OnlineMusicPage({super.key});
  @override
  State<OnlineMusicPage> createState() => _OnlineMusicPageState();
}

class _OnlineMusicPageState extends State<OnlineMusicPage> {
  final _catalog = ItunesCatalog();
  final _player = AudioPlayer();
  final _search = TextEditingController();
  List<OnlineTrack> _tracks = [];
  List<OnlineTrack> _queue = [];
  bool _loading = true;
  bool _shuffle = false;
  bool _playing = false;
  String? _message;
  OnlineTrack? _current;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadDiscovery();
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
    _player.currentIndexStream.listen((i) {
      if (!mounted || i == null || i < 0 || i >= _queue.length) return;
      setState(() => _current = _queue[i]);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _player.dispose();
    _catalog.dispose();
    super.dispose();
  }

  Future<void> _loadDiscovery() async {
    final generation = ++_generation;
    setState(() { _loading = true; _message = null; });
    try {
      final result = await _catalog.discover();
      if (!mounted || generation != _generation) return;
      setState(() { _tracks = result; _loading = false; });
      if (result.isEmpty) setState(() => _message = 'No playable previews are available right now.');
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() { _loading = false; _message = 'Music discovery is unavailable. Check your connection and try again.'; });
    }
  }

  Future<void> _searchTracks(String query) async {
    final generation = ++_generation;
    if (query.trim().isEmpty) { await _loadDiscovery(); return; }
    setState(() { _loading = true; _message = null; });
    try {
      final result = await _catalog.search(query.trim());
      if (!mounted || generation != _generation) return;
      setState(() { _tracks = result; _loading = false; if (result.isEmpty) _message = 'No playable previews found for this search.'; });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() { _loading = false; _message = 'Search is temporarily unavailable. Try again.'; });
    }
  }

  Future<void> _play(OnlineTrack track) async {
    final playable = _tracks.where((t) => t.previewUrl != null).toList();
    final index = playable.indexWhere((t) => t.id == track.id);
    if (index < 0) return;
    try {
      _queue = playable;
      await _player.setAudioSource(
        ConcatenatingAudioSource(
          useLazyPreparation: false,
          children: _queue.map((t) => AudioSource.uri(Uri.parse(t.previewUrl!))).toList(),
        ),
        initialIndex: index,
      );
      await _player.setShuffleModeEnabled(_shuffle);
      await _player.play();
      if (mounted) setState(() { _current = track; _message = 'Playing a preview'; });
    } catch (_) {
      if (mounted) setState(() => _message = 'This preview could not be played. Try another track.');
    }
  }

  Future<void> _toggleShuffle(bool value) async {
    setState(() => _shuffle = value);
    await _player.setShuffleModeEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF061426),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF061426), Color(0xFF102C4B), Color(0xFF11182E), Color(0xFF050B15)]),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
              child: Row(children: [
                const Icon(Icons.graphic_eq, color: Color(0xFFE6C58B), size: 28),
                const SizedBox(width: 10),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MMS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
                  Text('ONLINE MUSIC', style: TextStyle(fontSize: 10, letterSpacing: 2, color: Color(0xFFB9D6EC))),
                ])),
                IconButton(onPressed: _loadDiscovery, icon: const Icon(Icons.refresh)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: _searchTracks,
                decoration: InputDecoration(
                  hintText: 'Search songs, artists and albums',
                  prefixIcon: const Icon(Icons.search),
                  filled: true, fillColor: const Color(0x553A5575),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0x667FA7CA))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0x667FA7CA))),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 8),
              child: Row(children: [
                const Expanded(child: Text('Discover', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                const Text('Shuffle', style: TextStyle(color: Colors.white70)),
                Switch(value: _shuffle, onChanged: _toggleShuffle),
              ]),
            ),
            Expanded(child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _tracks.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off, size: 42, color: Color(0xFFB9D6EC)),
                    const SizedBox(height: 12),
                    Text(_message ?? 'No tracks available', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    TextButton(onPressed: _loadDiscovery, child: const Text('Try again')),
                  ])))
                : RefreshIndicator(onRefresh: _loadDiscovery, child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                    children: [
                      const Text('FEATURED PREVIEWS', style: TextStyle(fontSize: 11, letterSpacing: 1.8, color: Color(0xFFE6C58B), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      SizedBox(height: 190, child: ListView.separated(
                        scrollDirection: Axis.horizontal, itemCount: _tracks.take(12).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final t = _tracks[i];
                          return SizedBox(width: 145, child: InkWell(onTap: t.previewUrl == null ? null : () => _play(t), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(t.artworkUrl, width: 145, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _artFallback()))),
                            const SizedBox(height: 7),
                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white60)),
                          ])));
                        },
                      )),
                      const SizedBox(height: 22),
                      const Text('PLAYABLE TRACKS', style: TextStyle(fontSize: 11, letterSpacing: 1.8, color: Color(0xFFE6C58B), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ..._tracks.map((t) => ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(t.artworkUrl, width: 52, height: 52, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _artFallback())),
                        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60)),
                        trailing: Icon(t.previewUrl == null ? Icons.info_outline : Icons.play_circle_fill, color: t.previewUrl == null ? Colors.white38 : const Color(0xFFE6C58B), size: 28),
                        onTap: t.previewUrl == null ? null : () => _play(t),
                      )),
                    ],
                  ))),
            if (_current != null) Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xCC142943), border: Border.all(color: const Color(0x667FA7CA)), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.equalizer, color: Color(0xFFE6C58B)),
                const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_current!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(_current!.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white60)),
                ])),
                IconButton(onPressed: _player.seekToPrevious, icon: const Icon(Icons.skip_previous)),
                IconButton(onPressed: () => _playing ? _player.pause() : _player.play(), icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle, size: 34)),
                IconButton(onPressed: _player.seekToNext, icon: const Icon(Icons.skip_next)),
              ]),
            ),
            const Padding(padding: EdgeInsets.only(bottom: 7), child: Text('Preview clips • source and availability vary by catalog', style: TextStyle(fontSize: 10, color: Colors.white38))),
          ]),
        ),
      ),
    );
  }

  Widget _artFallback() => Container(width: 52, height: 52, color: const Color(0xFF263D5C), child: const Icon(Icons.music_note));
}
