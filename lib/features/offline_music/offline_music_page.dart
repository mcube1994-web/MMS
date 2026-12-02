import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

class OfflineMusicPage extends StatefulWidget {
  const OfflineMusicPage({super.key});

  @override
  State<OfflineMusicPage> createState() => _OfflineMusicPageState();
}

enum LibraryTab { tracks, albums, artists, playlists }

class _OfflineMusicPageState extends State<OfflineMusicPage> {
  final OnAudioQuery _query = OnAudioQuery();
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _search = TextEditingController();
  List<SongModel> _songs = [];
  bool _loading = false;
  bool _permissionDenied = false;
  String? _error;
  LibraryTab _tab = LibraryTab.tracks;
  SongModel? _current;
  bool _shuffle = false;
  int _sort = 0;

  @override
  void initState() {
    super.initState();
    _scanLibrary();
    _player.currentIndexStream.listen((index) {
      if (!mounted || index == null || index < 0 || index >= _songs.length) return;
      setState(() => _current = _songs[index]);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<bool> _requestAudioPermission() async {
    final status = await Permission.audio.request();
    if (status.isGranted) return true;
    // Android 12 and earlier expose local audio through the legacy storage permission.
    final legacy = await Permission.storage.request();
    return legacy.isGranted;
  }

  Future<void> _scanLibrary() async {
    setState(() {
      _loading = true;
      _error = null;
      _permissionDenied = false;
    });
    try {
      var granted = await _requestAudioPermission();
      if (!granted) {
        setState(() {
          _permissionDenied = true;
          _songs = [];
        });
        return;
      }
      final found = await _query.querySongs(
        sortType: SongSortType.TITLE,
        orderType: _sort == 0 ? OrderType.ASC_OR_SMALLER : OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );
      if (!mounted) return;
      setState(() => _songs = found.where((song) => (song.uri ?? '').isNotEmpty).toList());
    } catch (_) {
      if (mounted) setState(() => _error = "Couldn't scan music on this device. Try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<SongModel> get _visibleSongs {
    final q = _search.text.trim().toLowerCase();
    final list = _songs.where((song) {
      if (q.isEmpty) return true;
      return song.title.toLowerCase().contains(q) ||
          (song.artist ?? '').toLowerCase().contains(q) ||
          (song.album ?? '').toLowerCase().contains(q);
    }).toList();
    if (_sort == 1) list.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    if (_sort == 2) list.sort((a, b) => (a.artist ?? '').toLowerCase().compareTo((b.artist ?? '').toLowerCase()));
    return list;
  }

  Future<void> _playSong(SongModel song) async {
    final uri = song.uri;
    if (uri == null || uri.isEmpty) return;
    final queue = _visibleSongs;
    final index = queue.indexWhere((item) => item.id == song.id);
    try {
      await _player.setAudioSource(
        ConcatenatingAudioSource(
          children: queue.map((item) => AudioSource.uri(Uri.parse(item.uri!))).toList(),
        ),
        initialIndex: index < 0 ? 0 : index,
      );
      await _player.play();
      if (mounted) setState(() => _current = song);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't play this track. Try another file.")),
        );
      }
    }
  }

  String _duration(int? ms) {
    if (ms == null || ms <= 0) return '--:--';
    final d = Duration(milliseconds: ms);
    return '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final songs = _visibleSongs;
    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _AmbientBackdrop(),
          SafeArea(
            child: Column(
              children: [
                _header(),
                _searchBar(),
                const SizedBox(height: 14),
                _tabs(),
                const SizedBox(height: 22),
                _libraryHeading(songs.length),
                const SizedBox(height: 12),
                Expanded(child: _libraryBody(songs)),
                if (_current != null) _miniPlayer(),
                _bottomNavigation(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
    child: Row(
      children: [
        const Icon(Icons.graphic_eq_rounded, color: Color(0xFFFFD58A), size: 31),
        const SizedBox(width: 8),
        const Text('MMS', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('Offline Music', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          SizedBox(height: 3),
          Text('●  ON DEVICE', style: TextStyle(color: Color(0xFFB9D7E9), fontSize: 10, letterSpacing: 1.3)),
        ]),
        const Spacer(),
        _roundAction(Icons.tune_rounded, () => _showSortMenu()),
      ],
    ),
  );

  Widget _searchBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: _Glass(
      radius: 28,
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search your music',
          hintStyle: const TextStyle(color: Color(0xFFD1D8E6)),
          prefixIcon: const Icon(Icons.search_rounded, size: 27),
          suffixIcon: IconButton(
            tooltip: 'Clear search',
            onPressed: () { _search.clear(); setState(() {}); },
            icon: const Icon(Icons.close_rounded),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    ),
  );

  Widget _tabs() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: _Glass(
      radius: 25,
      padding: const EdgeInsets.all(5),
      child: Row(children: [
        _tabButton(LibraryTab.tracks, Icons.music_note_rounded, 'Tracks'),
        _tabButton(LibraryTab.albums, Icons.album_outlined, 'Albums'),
        _tabButton(LibraryTab.artists, Icons.person_outline_rounded, 'Artists'),
        _tabButton(LibraryTab.playlists, Icons.queue_music_rounded, 'Playlists'),
      ]),
    ),
  );

  Widget _tabButton(LibraryTab tab, IconData icon, String label) {
    final selected = _tab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: selected ? const LinearGradient(colors: [Color(0xFFFFD58A), Color(0xFFB989FF)]) : null,
            color: selected ? null : Colors.transparent,
            boxShadow: selected ? [BoxShadow(color: const Color(0xFFFFD58A).withOpacity(.22), blurRadius: 16)] : [],
          ),
          child: Column(children: [
            Icon(icon, size: 19, color: selected ? const Color(0xFF1A2034) : Colors.white70),
            const SizedBox(height: 4),
            FittedBox(child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: selected ? const Color(0xFF1A2034) : Colors.white))),
          ]),
        ),
      ),
    );
  }

  Widget _libraryHeading(int count) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your library', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text('$count tracks on this device', style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ]),
      const Spacer(),
      _Glass(
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        child: InkWell(
          onTap: _showSortMenu,
          child: Row(children: [
            const Icon(Icons.swap_vert_rounded, size: 18),
            const SizedBox(width: 6),
            Text(_sort == 2 ? 'Artist' : _sort == 1 ? 'Z–A' : 'A–Z', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ]),
        ),
      ),
    ]),
  );

  Widget _libraryBody(List<SongModel> songs) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_permissionDenied) {
      return _emptyState(Icons.library_music_outlined, 'Allow music access', 'MMS needs permission to show audio files stored on your phone.', 'Grant permission', _scanLibrary);
    }
    if (_error != null) return _emptyState(Icons.refresh_rounded, 'Library unavailable', _error!, 'Try again', _scanLibrary);
    if (songs.isEmpty) return _emptyState(Icons.music_off_rounded, 'No music found', 'Audio files stored on this device will appear here. Internet is not required.', 'Scan again', _scanLibrary);
    if (_tab != LibraryTab.tracks) {
      return _emptyState(Icons.auto_awesome_outlined, _tab == LibraryTab.albums ? 'Albums view' : _tab == LibraryTab.artists ? 'Artists view' : 'Playlists view', 'This view will be populated from the metadata available on your device.', 'Show tracks', () => setState(() => _tab = LibraryTab.tracks));
    }
    return RefreshIndicator(
      onRefresh: _scanLibrary,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        itemCount: songs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 9),
        itemBuilder: (context, index) {
          final song = songs[index];
          final active = _current?.id == song.id;
          return _Glass(
            radius: 21,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              onTap: () => _playSong(song),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  artworkBorder: BorderRadius.circular(13),
                  nullArtworkWidget: Container(
                    width: 58, height: 58,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF263D69), Color(0xFF764C91)])),
                    child: const Icon(Icons.music_note_rounded, color: Colors.white70, size: 28),
                  ),
                ),
              ),
              title: Text(song.title.isEmpty ? 'Unknown title' : song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: active ? const Color(0xFFFFD58A) : Colors.white)),
              subtitle: Text(song.artist?.isNotEmpty == true ? song.artist! : 'Unknown artist', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_duration(song.duration), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                  onSelected: (value) { if (value == 'play') _playSong(song); },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'play', child: Text('Play now'))],
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _emptyState(IconData icon, String title, String body, String action, VoidCallback onTap) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: const Color(0xFFD4B5FF)),
        const SizedBox(height: 15),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4)),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: onTap, child: Text(action)),
      ]),
    ),
  );

  Widget _miniPlayer() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
    child: _Glass(
      radius: 27,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      child: Row(children: [
        const CircleAvatar(radius: 22, backgroundColor: Color(0xFF253E68), child: Icon(Icons.music_note_rounded)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_current?.title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(_current?.artist ?? 'Unknown artist', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ])),
        IconButton(onPressed: _player.seekToPrevious, icon: const Icon(Icons.skip_previous_rounded)),
        StreamBuilder<PlayerState>(
          stream: _player.playerStateStream,
          builder: (context, snapshot) {
            final playing = snapshot.data?.playing ?? false;
            return IconButton(
              onPressed: () => playing ? _player.pause() : _player.play(),
              icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 39, color: const Color(0xFFD8B5FF)),
            );
          },
        ),
        IconButton(onPressed: _player.seekToNext, icon: const Icon(Icons.skip_next_rounded)),
      ]),
    ),
  );

  Widget _bottomNavigation() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
    child: _Glass(
      radius: 28,
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: const [
        _NavItem(Icons.home_outlined, 'Home'),
        _NavItem(Icons.music_note_rounded, 'Music', active: true),
        _NavItem(Icons.video_library_outlined, 'Library'),
        _NavItem(Icons.settings_outlined, 'Settings'),
      ]),
    ),
  );

  Widget _roundAction(IconData icon, VoidCallback action) => _Glass(
    radius: 40,
    padding: const EdgeInsets.all(12),
    child: InkWell(onTap: action, child: Icon(icon, size: 22)),
  );

  void _showSortMenu() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF17263E),
      builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const ListTile(title: Text('Sort music', style: TextStyle(fontWeight: FontWeight.bold))),
        ListTile(title: const Text('Title · A–Z'), onTap: () => Navigator.pop(context, 0)),
        ListTile(title: const Text('Title · Z–A'), onTap: () => Navigator.pop(context, 1)),
        ListTile(title: const Text('Artist'), onTap: () => Navigator.pop(context, 2)),
      ])),
    );
    if (selected != null) {
      setState(() => _sort = selected);
      if (selected < 2) await _scanLibrary();
    }
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.radius = 20, this.padding = EdgeInsets.zero});
  final Widget child;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xA61B2B45),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withOpacity(.22)),
          boxShadow: [BoxShadow(color: const Color(0xFF9B70FF).withOpacity(.08), blurRadius: 18)],
        ),
        child: child,
      ),
    ),
  );
}

class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop();
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    const DecoratedBox(decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF06172D), Color(0xFF16395D), Color(0xFF211A3D), Color(0xFF070D1A)]),
    )),
    Positioned(top: 80, right: -80, child: _glow(const Color(0xFF398DCE), 230)),
    Positioned(bottom: 180, left: -100, child: _glow(const Color(0xFF9A4BCA), 240)),
    Positioned(bottom: 0, right: 0, left: 0, height: 260, child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, const Color(0xFF040A14).withOpacity(.65)])))),
  ]);
  static Widget _glow(Color color, double size) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(.12), boxShadow: [BoxShadow(color: color.withOpacity(.24), blurRadius: 90, spreadRadius: 30)]));
}

class _NavItem extends StatelessWidget {
  const _NavItem(this.icon, this.label, {this.active = false});
  final IconData icon;
  final String label;
  final bool active;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: active ? const Color(0xFFFFD58A) : Colors.white70, size: 23),
    const SizedBox(height: 3),
    Text(label, style: TextStyle(fontSize: 10, color: active ? Colors.white : Colors.white70)),
  ]);
}
