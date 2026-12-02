import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mms/features/online_music/itunes_catalog.dart';

const _black = Color(0xFF050505);
const _blue = Color(0xFF9ADFFF);
const _gold = Color(0xFFE8C98D);

class OnlineMusicPage extends StatefulWidget {
  const OnlineMusicPage({super.key});
  @override
  State<OnlineMusicPage> createState() => _OnlineMusicPageState();
}

class _OnlineMusicPageState extends State<OnlineMusicPage> {
  final _catalog = ItunesCatalog();
  final _player = AudioPlayer();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  List<OnlineTrack> _tracks = [];
  List<OnlineTrack> _queue = [];
  bool _loading = true, _shuffle = false, _playing = false;
  String? _message;
  OnlineTrack? _current;
  int _generation = 0, _tab = 0;

  static const _moods = ['Energise', 'Relax', 'Feel good', 'Work out', 'Party', 'Commute', 'Focus'];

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
    _searchFocus.dispose();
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
    setState(() { _loading = true; _message = null; _tab = 0; });
    try {
      final result = await _catalog.search(query.trim());
      if (!mounted || generation != _generation) return;
      setState(() { _tracks = result; _loading = false; if (result.isEmpty) _message = 'No playable previews found.'; });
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
      if (mounted) setState(() { _current = track; _message = null; });
    } catch (_) {
      if (mounted) setState(() => _message = 'This preview could not be played. Try another track.');
    }
  }

  Future<void> _togglePlayback() async {
    if (_playing) {
      await _player.pause();
    } else if (_player.audioSource != null) {
      await _player.play();
    } else if (_tracks.isNotEmpty) {
      final playable = _tracks.where((t) => t.previewUrl != null).toList();
      if (playable.isNotEmpty) await _play(playable.first);
    }
  }

  Widget _art(String url, {double? width, double? height, double radius = 9}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? Container(width: width, height: height, color: const Color(0xFF202A32),
              child: const Icon(Icons.music_note_rounded, color: Colors.white54))
          : Image.network(url, width: width, height: height, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(width: width, height: height,
                color: const Color(0xFF202A32), child: const Icon(Icons.music_note, color: Colors.white54))),
    );
  }

  Widget _moodChip(String label) => Padding(
    padding: const EdgeInsets.only(right: 9),
    child: ActionChip(
      onPressed: () => _searchTracks(label),
      label: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white)),
      backgroundColor: const Color(0xFF202A30),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
    ),
  );

  Widget _featuredBanner() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    decoration: BoxDecoration(color: _blue, borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your sound, your world', style: TextStyle(color: Color(0xFF10212B), fontSize: 15, fontWeight: FontWeight.w800)),
        SizedBox(height: 3),
        Text('Discover songs, artists and new favourites', style: TextStyle(color: Color(0xFF203D4C), fontSize: 11)),
      ])),
      Container(width: 38, height: 38, decoration: const BoxDecoration(color: Color(0x33203D4C), shape: BoxShape.circle),
        child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF10212B), size: 25)),
    ]),
  );

  Widget _mixGrid() {
    final items = _tracks.take(9).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, crossAxisSpacing: 7, mainAxisSpacing: 9, childAspectRatio: .78,
      ),
      itemBuilder: (context, i) {
        final t = items[i];
        return InkWell(
          onTap: t.previewUrl == null ? null : () => _play(t),
          borderRadius: BorderRadius.circular(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Stack(fit: StackFit.expand, children: [
              _art(t.artworkUrl, radius: 9),
              if (t.previewUrl != null)
                const Positioned(right: 7, bottom: 7, child: CircleAvatar(
                  radius: 14, backgroundColor: Color(0xCC000000),
                  child: Icon(Icons.play_arrow_rounded, size: 19, color: Colors.white))),
            ])),
            const SizedBox(height: 5),
            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: Colors.white60)),
          ]),
        );
      },
    );
  }

  Widget _songMixes() {
    final items = _tracks.skip(9).take(15).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(children: items.map((t) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _art(t.artworkUrl, width: 58, height: 58, radius: 6),
      title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, color: Colors.white60)),
      trailing: IconButton(
        onPressed: t.previewUrl == null ? null : () => _play(t),
        icon: const Icon(Icons.more_vert, color: Colors.white70),
      ),
      onTap: t.previewUrl == null ? null : () => _play(t),
    )).toList());
  }

  Widget _miniPlayer() {
    if (_current == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(color: const Color(0xFF24282B), borderRadius: BorderRadius.circular(9)),
      child: Row(children: [
        _art(_current!.artworkUrl, width: 43, height: 43, radius: 5),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_current!.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          Text(_current!.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: Colors.white60)),
        ])),
        IconButton(onPressed: _player.seekToPrevious, icon: const Icon(Icons.skip_previous, size: 25)),
        IconButton(onPressed: _togglePlayback, icon: Icon(_playing ? Icons.pause : Icons.play_arrow, size: 29)),
        IconButton(onPressed: _player.seekToNext, icon: const Icon(Icons.skip_next, size: 25)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 10, 17, 9),
          child: Row(children: [
            const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF3B52), size: 31),
            const SizedBox(width: 5),
            const Expanded(child: Text('Music', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.5))),
            IconButton(onPressed: _loadDiscovery, icon: const Icon(Icons.notifications_none_rounded)),
            const CircleAvatar(radius: 15, backgroundColor: Color(0xFF35414A), child: Icon(Icons.person, size: 18)),
          ]),
        ),
        SizedBox(height: 43, child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          children: _moods.map(_moodChip).toList(),
        )),
        const SizedBox(height: 12),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: _gold))
          : _tracks.isEmpty
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off, size: 40, color: Colors.white54),
                const SizedBox(height: 10),
                Text(_message ?? 'No tracks available', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                TextButton(onPressed: _loadDiscovery, child: const Text('Try again')),
              ]))
            : RefreshIndicator(
                color: _gold, backgroundColor: const Color(0xFF252525), onRefresh: _loadDiscovery,
                child: ListView(padding: const EdgeInsets.fromLTRB(15, 0, 15, 12), children: [
                  _featuredBanner(),
                  const SizedBox(height: 25),
                  _mixGrid(),
                  const SizedBox(height: 28),
                  Row(children: [
                    const Expanded(child: Text('Song mixes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
                    TextButton(onPressed: () => setState(() => _tab = 2),
                      child: const Text('Play all', style: TextStyle(color: Colors.white70, fontSize: 11))),
                  ]),
                  _songMixes(),
                  if (_message != null) Text(_message!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)),
                  const SizedBox(height: 12),
                  const Center(child: Text('Preview samples • Apple iTunes catalog', style: TextStyle(fontSize: 9, color: Colors.white38))),
                ]),
              )),
        _miniPlayer(),
      ])),
      bottomNavigationBar: NavigationBar(
        height: 64,
        backgroundColor: _black,
        indicatorColor: Colors.transparent,
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 1) FocusScope.of(context).requestFocus(_searchFocus);
          if (i == 2) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Your Library is coming in the next build.')));
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Library'),
        ],
      ),
    );
  }
}
