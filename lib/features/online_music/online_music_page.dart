import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mms/features/online_music/itunes_catalog.dart';
import 'package:mms/features/equalizer/equalizer_page.dart';
import 'package:mms/features/assistant/hey_joy_button.dart';
import 'package:mms/features/visualizer/visualizer_page.dart';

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

  Future<String?> _handleVoiceCommand(String command) async {
    if (command.contains('pause')) { await _player.pause(); return 'Paused.'; }
    if (command.contains('resume') || command.contains('continue')) {
      if (_player.audioSource == null) return 'No song is loaded yet.';
      await _player.play(); return 'Resuming.';
    }
    if (command.contains('next')) {
      if (_player.hasNext) { await _player.seekToNext(); return 'Next song.'; }
      return 'There is no next song in the queue.';
    }
    if (command.contains('previous') || command.contains('back')) {
      if (_player.hasPrevious) { await _player.seekToPrevious(); return 'Previous song.'; }
      return 'There is no previous song in the queue.';
    }
    if (command.contains('stop')) { await _player.stop(); return 'Playback stopped.'; }
    if (command.contains('last song')) {
      if (_current != null) { await _play(_current!); return 'Playing your last selected song.'; }
      return 'No previous song is saved in this session.';
    }
    if (command.contains('play')) {
      if (_player.audioSource != null) { await _player.play(); return 'Playing.'; }
      final playable = _tracks.where((t) => t.previewUrl != null).toList();
      if (playable.isNotEmpty) { await _play(playable.first); return 'Playing the first available preview.'; }
      return 'No playable preview is available.';
    }
    return 'Try Play, Pause, Resume, Next, Previous or Stop.';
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

  void _openFullScreen() {
    if (_current == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FullScreenRadioView(
        initialTrack: _current!,
        queue: _queue,
        player: _player,
      ),
    ));
  }

  Widget _miniPlayer() {
    if (_current == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: _openFullScreen,
      child: Container(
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
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 10, 17, 9),
          child: Row(children: [
            const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF3B52), size: 31),
            const SizedBox(width: 5),
            const Expanded(child: Text('Music', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.5))),
            IconButton(onPressed: () { final id = _player.androidAudioSessionId; Navigator.of(context).push(MaterialPageRoute(builder: (_) => EqualizerPage(audioSessionId: id))); }, tooltip: '10-Band EQ', icon: const Icon(Icons.equalizer_rounded)),
            IconButton(onPressed: () { final id = _player.androidAudioSessionId; Navigator.of(context).push(MaterialPageRoute(builder: (_) => VisualizerPage(audioSessionId: id))); }, tooltip: 'Visualizer', icon: const Icon(Icons.blur_circular_rounded)),
            IconButton(onPressed: _loadDiscovery, icon: const Icon(Icons.refresh_rounded)),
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
      floatingActionButton: HeyJoyButton(onCommand: _handleVoiceCommand),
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


class FullScreenRadioView extends StatefulWidget {
  const FullScreenRadioView({
    super.key,
    required this.initialTrack,
    required this.queue,
    required this.player,
  });

  final OnlineTrack initialTrack;
  final List<OnlineTrack> queue;
  final AudioPlayer player;

  @override
  State<FullScreenRadioView> createState() => _FullScreenRadioViewState();
}

class _FullScreenRadioViewState extends State<FullScreenRadioView> {
  late OnlineTrack _track;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _track = widget.initialTrack;
    _playing = widget.player.playing;
    widget.player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
    widget.player.currentIndexStream.listen((i) {
      if (!mounted || i == null || i < 0 || i >= widget.queue.length) return;
      setState(() => _track = widget.queue[i]);
    });
  }

  Widget _cover() {
    if (_track.artworkUrl.isEmpty) {
      return Container(color: const Color(0xFF101820),
        child: const Center(child: Icon(Icons.graphic_eq, size: 100, color: Colors.white24)));
    }
    return Image.network(
      _track.artworkUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(color: const Color(0xFF101820)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        Positioned.fill(child: _cover()),
        Positioned.fill(child: Container(color: const Color(0x99000000))),
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.black.withValues(alpha: .15), Colors.black.withValues(alpha: .28), Colors.black.withValues(alpha: .92)]),
        ))),
        SafeArea(child: Stack(children: [
          Positioned(
            top: 8, left: 14, right: 14,
            child: Row(children: [
              IconButton(onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 32)),
              const Expanded(child: Text('NOW PLAYING', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, letterSpacing: 2.5, fontWeight: FontWeight.w800, color: Colors.white70))),
              IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert, color: Colors.white)),
            ]),
          ),
          DraggableScrollableSheet(
            initialChildSize: .25,
            minChildSize: .19,
            maxChildSize: .78,
            snap: true,
            snapSizes: const [.25, .78],
            builder: (context, scrollController) => Container(
              decoration: BoxDecoration(
                color: const Color(0xF20A0D11),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                border: Border.all(color: const Color(0x44FFFFFF)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
                children: [
                  Center(child: Container(width: 42, height: 4,
                    decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(9)))),
                  const SizedBox(height: 22),
                  Text(_track.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(_track.artist, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Colors.white60)),
                  const SizedBox(height: 23),
                  StreamBuilder<Duration>(
                    stream: widget.player.positionStream,
                    builder: (context, snapshot) {
                      final duration = widget.player.duration ?? Duration.zero;
                      final position = snapshot.data ?? Duration.zero;
                      final max = duration.inMilliseconds.toDouble().clamp(1, double.infinity);
                      return Column(children: [
                        Slider(
                          value: position.inMilliseconds.toDouble().clamp(0.0, max).toDouble(),
                          max: max.toDouble(),
                          activeColor: _gold,
                          inactiveColor: Colors.white24,
                          onChanged: (v) => widget.player.seek(Duration(milliseconds: v.round())),
                        ),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(_time(position), style: const TextStyle(fontSize: 10, color: Colors.white54)),
                          Text(_time(duration), style: const TextStyle(fontSize: 10, color: Colors.white54)),
                        ]),
                      ]);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    IconButton(onPressed: widget.player.seekToPrevious,
                      icon: const Icon(Icons.skip_previous_rounded, size: 34, color: Colors.white)),
                    IconButton(
                      onPressed: () => _playing ? widget.player.pause() : widget.player.play(),
                      icon: Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                        size: 66, color: _gold),
                    ),
                    IconButton(onPressed: widget.player.seekToNext,
                      icon: const Icon(Icons.skip_next_rounded, size: 34, color: Colors.white)),
                  ]),
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 8),
                  const Text('UP NEXT', style: TextStyle(fontSize: 10, letterSpacing: 2, color: Colors.white54, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ...widget.queue.map((song) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(borderRadius: BorderRadius.circular(6),
                      child: song.artworkUrl.isEmpty
                        ? const SizedBox(width: 44, height: 44, child: Icon(Icons.music_note))
                        : Image.network(song.artworkUrl, width: 44, height: 44, fit: BoxFit.cover)),
                    title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                    subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Colors.white54)),
                    onTap: () async {
                      final i = widget.queue.indexWhere((x) => x.id == song.id);
                      if (i >= 0) await widget.player.seek(Duration.zero, index: i);
                    },
                  )),
                ],
              ),
            ),
          ),
        ])),
      ]),
    );
  }

  String _time(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
