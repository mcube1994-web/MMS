import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mms/features/online_music/itunes_catalog.dart';

const _bg = Color(0xFF071321);
const _gold = Color(0xFFE7C98F);
const _ice = Color(0xFFB8D8F2);
const _glass = Color(0xB5122740);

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
  bool _loading = true, _shuffle = false, _playing = false;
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
      setState(() {
        _tracks = result;
        _loading = false;
        if (result.isEmpty) _message = 'No playable previews found for this search.';
      });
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

  Widget _cover(String url, {double size = 58, double radius = 16}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? _coverFallback(size)
          : Image.network(url, width: size, height: size, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _coverFallback(size)),
    );
  }

  Widget _coverFallback(double size) => Container(
    width: size, height: size,
    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF234A70), Color(0xFF292747)])),
    child: Icon(Icons.graphic_eq_rounded, size: size * .42, color: _ice),
  );

  Widget _panel({required Widget child, EdgeInsets padding = const EdgeInsets.all(15), double radius = 23}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _glass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x557FA9D0)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 10))],
      ),
      child: child,
    );
  }

  Widget _heading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: .2)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white54)),
    ],
  );

  Widget _feature(OnlineTrack track) => SizedBox(
    height: 218,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(27),
      child: Stack(children: [
        Positioned.fill(child: track.artworkUrl.isEmpty ? _coverFallback(240) : Image.network(
          track.artworkUrl, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _coverFallback(240),
        )),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
            colors: [Color(0xF2071425), Color(0xC9071425), Color(0x22071425)]),
        ))),
        Padding(
          padding: const EdgeInsets.all(19),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0x33E7C98F), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0x88E7C98F))),
                child: const Text('FEATURED PREVIEW', style: TextStyle(fontSize: 9, letterSpacing: 1.3, color: _gold, fontWeight: FontWeight.w900)),
              ),
              const Spacer(),
              const Icon(Icons.auto_awesome, color: _gold, size: 19),
            ]),
            const Spacer(),
            Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 24, height: 1.08, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ice, fontSize: 12)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: track.previewUrl == null ? null : () => _play(track),
              style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: const Color(0xFF142238)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('PLAY PREVIEW', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8)),
            ),
          ]),
        ),
      ]),
    ),
  );

  Widget _trackTile(OnlineTrack track, int index) {
    final selected = _current?.id == track.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: _panel(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        radius: 18,
        child: Row(children: [
          _cover(track.artworkUrl, size: 52, radius: 13),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: selected ? _gold : Colors.white)),
            const SizedBox(height: 4),
            Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.white60)),
          ])),
          Text((index + 1).toString().padLeft(2, '0'), style: const TextStyle(fontSize: 10, color: Colors.white30)),
          IconButton(
            tooltip: track.previewUrl == null ? 'Preview unavailable' : 'Play preview',
            onPressed: track.previewUrl == null ? null : () => _play(track),
            icon: Icon(selected && _playing ? Icons.graphic_eq_rounded : Icons.play_circle_fill_rounded,
              color: track.previewUrl == null ? Colors.white24 : _gold, size: 28),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = _current ?? (_tracks.isNotEmpty ? _tracks.first : null);
    return Scaffold(
      backgroundColor: _bg,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF071321), Color(0xFF102B49), Color(0xFF11162D), Color(0xFF050B13)],
        )),
        child: SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(19, 15, 18, 14),
            child: Row(children: [
              Container(
                width: 43, height: 43,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: const LinearGradient(colors: [Color(0xFF234A70), Color(0xFF25284A)]),
                  border: Border.all(color: const Color(0x7797C5EA)),
                  boxShadow: const [BoxShadow(color: Color(0x332A8ACB), blurRadius: 17)],
                ),
                child: const Icon(Icons.graphic_eq_rounded, color: _gold, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('MMS', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 2.4)),
                SizedBox(height: 2),
                Text('MUSIC  •  MOVIE  •  STORY', style: TextStyle(fontSize: 8, letterSpacing: 1.7, color: _ice, fontWeight: FontWeight.w700)),
              ])),
              IconButton(tooltip: 'Refresh', onPressed: _loading ? null : _loadDiscovery,
                icon: const Icon(Icons.refresh_rounded, color: _ice)),
            ]),
          ),
          Expanded(child: _loading
            ? const Center(child: CircularProgressIndicator(color: _gold))
            : _tracks.isEmpty
              ? Center(child: _panel(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off_rounded, size: 40, color: _ice),
                  const SizedBox(height: 12),
                  Text(_message ?? 'No tracks available', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                  TextButton(onPressed: _loadDiscovery, child: const Text('TRY AGAIN')),
                ])))
              : RefreshIndicator(
                  color: _gold, backgroundColor: const Color(0xFF142A42), onRefresh: _loadDiscovery,
                  child: ListView(padding: const EdgeInsets.fromLTRB(18, 2, 18, 18), children: [
                    _panel(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
                      radius: 17,
                      child: Row(children: [
                        const Icon(Icons.search_rounded, color: _ice, size: 21),
                        const SizedBox(width: 9),
                        Expanded(child: TextField(
                          controller: _search, textInputAction: TextInputAction.search,
                          onSubmitted: _searchTracks, style: const TextStyle(fontSize: 13),
                          decoration: const InputDecoration(hintText: 'Search songs, artists, albums',
                            hintStyle: TextStyle(color: Colors.white38, fontSize: 12), border: InputBorder.none),
                        )),
                        if (_search.text.isNotEmpty)
                          IconButton(onPressed: () { _search.clear(); _loadDiscovery(); }, icon: const Icon(Icons.close, size: 17)),
                      ]),
                    ),
                    const SizedBox(height: 21),
                    Row(children: [
                      const Expanded(child: Text('YOUR SOUND UNIVERSE', style: TextStyle(fontSize: 10, letterSpacing: 2, color: _ice, fontWeight: FontWeight.w900))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0x332D5778), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0x557FA9D0))),
                        child: const Row(children: [Icon(Icons.public, size: 12, color: _gold), SizedBox(width: 5),
                          Text('ONLINE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: _ice, fontWeight: FontWeight.w800))]),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    if (featured != null) _feature(featured),
                    const SizedBox(height: 23),
                    Row(children: [
                      Expanded(child: _heading('Discover', 'Handpicked music previews')),
                      _panel(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), radius: 30,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.shuffle_rounded, size: 15, color: _gold),
                          const SizedBox(width: 4),
                          const Text('SHUFFLE', style: TextStyle(fontSize: 9, letterSpacing: .7, color: _ice, fontWeight: FontWeight.w800)),
                          Switch.adaptive(value: _shuffle, onChanged: _toggleShuffle, activeColor: _gold,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    SizedBox(height: 164, child: ListView.separated(
                      scrollDirection: Axis.horizontal, itemCount: _tracks.take(12).length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final t = _tracks[i];
                        return SizedBox(width: 119, child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: t.previewUrl == null ? null : () => _play(t),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: Stack(children: [
                              Positioned.fill(child: _cover(t.artworkUrl, size: 119, radius: 17)),
                              Positioned(right: 7, bottom: 7, child: Container(
                                width: 30, height: 30,
                                decoration: BoxDecoration(color: const Color(0xDD071321), shape: BoxShape.circle, border: Border.all(color: const Color(0x88E7C98F))),
                                child: const Icon(Icons.play_arrow_rounded, color: _gold, size: 20),
                              )),
                            ])),
                            const SizedBox(height: 7),
                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.white54)),
                          ]),
                        ));
                      },
                    )),
                    const SizedBox(height: 23),
                    _heading('Track list', '${_tracks.length} results • preview availability varies'),
                    const SizedBox(height: 12),
                    ..._tracks.asMap().entries.map((e) => _trackTile(e.value, e.key)),
                    if (_message != null) Padding(padding: const EdgeInsets.only(top: 8),
                      child: Text(_message!, style: const TextStyle(color: _gold, fontSize: 11))),
                    const SizedBox(height: 5),
                    const Center(child: Text('Preview samples • Apple iTunes catalog', style: TextStyle(fontSize: 9, color: Colors.white38))),
                  ]),
                ),
          ),
          if (_current != null) Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
            child: _panel(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8), radius: 20,
              child: Row(children: [
                _cover(_current!.artworkUrl, size: 44, radius: 12),
                const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_current!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(_current!.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.white54)),
                ])),
                IconButton(onPressed: _player.seekToPrevious, icon: const Icon(Icons.skip_previous_rounded, color: _ice)),
                IconButton(onPressed: _togglePlayback, icon: Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 32, color: _gold)),
                IconButton(onPressed: _player.seekToNext, icon: const Icon(Icons.skip_next_rounded, color: _ice)),
              ]),
            ),
          ),
          const SizedBox(height: 8),
        ])),
      ),
    );
  }
}
