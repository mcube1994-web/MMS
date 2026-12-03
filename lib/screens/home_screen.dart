import 'dart:ui';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'equalizer_screen.dart';
import 'sound_environment_screen.dart';
import 'anime_browser_screen.dart';
import 'online_music_screen.dart';
import 'movie_browser_screen.dart';
import 'offline_video_screen.dart';
import '../audio/cube_playback_bridge.dart';
import '../audio/cube_equalizer_bridge.dart';
import '../widgets/video_live_background.dart';
import '../background/scenic_gif_manifest.dart';
import '../background/scenic_city_location.dart';
import '../background/scenic_scene_selector.dart';
import '../background/scenic_weather_provider.dart';
import 'mms_fullscreen_player_screen.dart';
import 'mind_space_screen.dart';
import 'playlist_detail_screen.dart';

const ink = Color(0xFFF9F8FF);
const muted = Color(0xFFDCE0FF);
const violet = Color(0xFF8B6CFA);
const pink = Color(0xFFF28CCF);
const glass = Color(0x36FFFFFF);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  int scenicWeatherRevision = 0;
  bool _showNavigationBubble = false;
  final search = TextEditingController();
  static const _shortcutEvents = EventChannel('com.mms/shortcut_events');
  StreamSubscription<dynamic>? _shortcutSubscription;

  @override
  void initState() {
    super.initState();
    _shortcutSubscription = _shortcutEvents.receiveBroadcastStream().listen(
      _handleAssistiveShortcut, onError: (_) {},
    );
  }

  void _handleAssistiveShortcut(dynamic raw) {
    if (!mounted || raw is! String) return;
    switch (raw) {
      case 'home': setState(() => tab = 0); break;
      case 'library': setState(() => tab = 2); break;
      case 'explore': setState(() => tab = 1); break;
      case 'eq':
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CubeEqualizerScreen()));
        break;
      case 'visualizer': openVisualizer(); break;
      case 'sound':
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CubeSoundEnvironmentScreen()));
        break;
      case 'player': openPlayer(); break;
      case 'online_music':
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CubeOnlineMusicScreen()));
        break;
    }
  }

  @override
  void dispose() {
    _shortcutSubscription?.cancel();
    search.dispose();
    super.dispose();
  }

  void openPlayer() {
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()));
  }

  void openVisualizer() {
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const MmsFullscreenPlayerScreen()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBody: true,
        backgroundColor: const Color(0xFF8E9BE0),
        body: Stack(children: [
          Positioned.fill(
            child: _Backdrop(key: ValueKey(scenicWeatherRevision)),
          ),
          SafeArea(
            bottom: false,
            child: IndexedStack(index: tab, children: [
              _home(),
              _explore(),
              const _LibraryScreen(),
            ]),
          ),
          if (_showNavigationBubble)
            Positioned(
              right: 18,
              bottom: 104,
              child: _MmsNavigationPanel(
                onClose: () => setState(() => _showNavigationBubble = false),
                onSelect: (shortcut) {
                  setState(() => _showNavigationBubble = false);
                  _handleAssistiveShortcut(shortcut);
                },
              ),
            ),
          Positioned(
            right: 18,
            bottom: 28,
            child: SafeArea(
              top: false,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => setState(() => _showNavigationBubble = !_showNavigationBubble),
                  child: Ink(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Color(0xFFF3D8FF), Color(0xFF8B6CFA)]),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: const [BoxShadow(color: Color(0x553B286E), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    child: Icon(_showNavigationBubble ? Icons.close_rounded : Icons.grid_view_rounded,
                      color: Colors.white, size: 25),
                  ),
                ),
              ),
            ),
          ),
        ]),
        bottomNavigationBar: _Dock(
          selected: tab,
          onTap: (i) => setState(() => tab = i),
        ),
      );

  Widget _home() => ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          Row(children: [
            _CircleButton(Icons.menu_rounded, _menu),
            const Spacer(),
            _CircleButton(Icons.notifications_none_rounded, _notifications,
                dot: true),
            const SizedBox(width: 11),
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    colors: [Color(0xFFFFD4EB), Color(0xFF877BF2)]),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white),
            ),
          ]),
          const SizedBox(height: 22),
          const Text('Good Morning',
              style: TextStyle(color: muted, fontSize: 15)),
          const SizedBox(height: 3),
          const Text('Welcome back 👋',
              style: TextStyle(
                  color: ink, fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          _Search(controller: search, onSubmit: (_) => setState(() => tab = 1)),
          const SizedBox(height: 20),
          _Featured(onPlay: openPlayer),
          const SizedBox(height: 23),
          const _Heading('Your destinations'),
          const SizedBox(height: 13),
          _MainGateways(
            onOnline: () => Navigator.push(context, MaterialPageRoute<void>(
              builder: (_) => const CubeOnlineMusicScreen())),
            onOffline: () => setState(() => tab = 2),
            onMovie: () => Navigator.push(context, MaterialPageRoute<void>(
              builder: (_) => const MovieBrowserScreen())),
          ),
          const SizedBox(height: 22),
          const _Heading('Recently Played', action: 'See All'),
          const SizedBox(height: 12),
          _RecentTile(
            image: 'assets/cube_player_art.webp',
            title: 'Your music will appear here',
            subtitle: 'Add songs to your MMS library',
            onTap: () => setState(() => tab = 2),
          ),
          const SizedBox(height: 9),
          _RecentTile(
            image: 'assets/cube_mood_art.webp',
            title: 'Discover your next favorite',
            subtitle: 'Explore your music collection',
            onTap: () => setState(() => tab = 1),
          ),
          const SizedBox(height: 13),
          _MiniPlayer(onTap: openPlayer),
        ],
      );

  Widget _explore() => ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          const Text('Explore',
              style: TextStyle(
                  color: ink, fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Find a sound for every moment',
              style: TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 20),
          _Search(controller: search, onSubmit: (_) {}),
          const SizedBox(height: 24),
          const _Heading('Browse moods'),
          const SizedBox(height: 14),
          const _MoodGrid(),
          const SizedBox(height: 22),
          _Featured(onPlay: openPlayer),
          const SizedBox(height: 18),
          _ExploreLink(
              icon: Icons.video_library_rounded,
              title: 'Offline Videos',
              subtitle: 'Play videos stored on this device',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const OfflineVideoScreen()))),
          _ExploreLink(
              icon: Icons.cloud_download_rounded,
              title: 'Online Music',
              subtitle: 'Search available music providers without login',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const CubeOnlineMusicScreen()))),
          _ExploreLink(
              icon: Icons.graphic_eq_rounded,
              title: 'Immersive Visualizers',
              subtitle: 'Explore 16 immersive audio-reactive worlds',
              onTap: openVisualizer),
          _ExploreLink(
              icon: Icons.library_music_rounded,
              title: 'My Library',
              subtitle: 'Your songs, albums and playlists',
              onTap: () => setState(() => tab = 2)),
        ],
      );

  void _menu() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF697BC0),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (c) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(c).size.height * .82,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('MMS',
                    style: TextStyle(
                        color: ink,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w800)),
                _SheetRow(Icons.home_rounded, 'Home', () {
                  Navigator.pop(c);
                  setState(() => tab = 0);
                }),
                _SheetRow(Icons.explore_rounded, 'Explore', () {
                  Navigator.pop(c);
                  setState(() => tab = 1);
                }),
                _SheetRow(Icons.auto_stories_rounded, 'Mind Space · Night Radio', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const MindSpaceScreen()));
                }),
                _SheetRow(Icons.library_music_rounded, 'My Library', () {
                  Navigator.pop(c);
                  setState(() => tab = 2);
                }),
                _SheetRow(Icons.tune_rounded, 'Equalizer · 10 Band AI', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const CubeEqualizerScreen()));
                }),
                _SheetRow(Icons.surround_sound_rounded, 'Sound Environment', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const CubeSoundEnvironmentScreen()));
                }),
                _SheetRow(Icons.movie_creation_outlined, 'Movies', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const MovieBrowserScreen()));
                }),
                _SheetRow(Icons.play_circle_outline_rounded, 'Anime', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const AnimeBrowserScreen()));
                }),
                _SheetRow(Icons.cloud_rounded, 'Scenic Weather Location', () async {
                  Navigator.pop(c);
                  final changed = await _chooseWeatherCity();
                  if (changed && mounted) {
                    setState(() => scenicWeatherRevision++);
                  }
                }),
                _SheetRow(Icons.graphic_eq_rounded, 'Visualizers', () {
                  Navigator.pop(c);
                  openVisualizer();
                }),
              ]),
            ),
          ),
        ),
      );


  Future<bool> _chooseWeatherCity() async {
    final controller = TextEditingController();
    final store = ScenicCityLocationStore();
    var busy = false;
    var error = '';
    var locationChanged = false;
    var current = await store.read();
    if (!mounted) {
      controller.dispose();
      store.dispose();
      return false;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Scenic Weather Location'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(current == null
                  ? 'Choose a city to let MMS match its background to local weather.'
                  : 'Current city: ${current?.name ?? 'Unknown city'}'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'City name',
                  hintText: 'e.g. Kathmandu',
                ),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(error, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
          actions: [
            if (current != null)
              TextButton(
                onPressed: busy ? null : () async {
                  setDialogState(() { busy = true; error = ''; });
                  try {
                    await store.clear();
                    current = null;
                    locationChanged = true;
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  } catch (_) {
                    setDialogState(() { error = 'Could not clear the saved city.'; busy = false; });
                  }
                },
                child: const Text('Remove'),
              ),
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: busy ? null : () async {
                setDialogState(() { busy = true; error = ''; });
                try {
                  final selected = await store.searchAndSave(controller.text);
                  if (selected == null) {
                    setDialogState(() { error = 'No matching city found. Try a more specific name.'; busy = false; });
                    return;
                  }
                  locationChanged = true;
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (e) {
                  setDialogState(() { error = e.toString().replaceFirst('Bad state: ', ''); busy = false; });
                }
              },
              child: Text(busy ? 'Searching…' : 'Save city'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    store.dispose();
    return locationChanged;
  }

  void _notifications() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF697BC0),
        builder: (_) => const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(26),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.notifications_none_rounded, color: ink, size: 34),
              SizedBox(height: 12),
              Text('You’re all caught up',
                  style: TextStyle(
                      color: ink, fontSize: 18, fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('New music and app updates will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted)),
              SizedBox(height: 12),
            ]),
          ),
        ),
      );
}

class _MmsNavigationPanel extends StatelessWidget {
  const _MmsNavigationPanel({required this.onClose, required this.onSelect});
  final VoidCallback onClose;
  final ValueChanged<String> onSelect;

  static const _items = <(String, String, IconData)>[
    ('player', 'Now Playing', Icons.play_circle_outline_rounded),
    ('eq', 'Equalizer', Icons.tune_rounded),
    ('visualizer', 'Visualizer', Icons.graphic_eq_rounded),
    ('sound', 'Sound Environment', Icons.surround_sound_rounded),
    ('library', 'Music Library', Icons.library_music_rounded),
    ('online_music', 'Online Music', Icons.cloud_download_rounded),
    ('explore', 'Explore', Icons.explore_rounded),
    ('home', 'MMS Home', Icons.home_rounded),
  ];

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Container(
      width: 238,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xF2222633),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(.18)),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 8))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Expanded(child: Text('MMS NAVIGATION', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1))),
          IconButton(visualDensity: VisualDensity.compact, onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 18)),
        ]),
        for (final item in _items)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelect(item.$1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              child: Row(children: [
                Icon(item.$3, color: const Color(0xFFE1D7FF), size: 19),
                const SizedBox(width: 12),
                Text(item.$2, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
      ]),
    ),
  );
}

class _LibraryScreen extends StatefulWidget {
  const _LibraryScreen();
  @override
  State<_LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<_LibraryScreen> {
  int selected = 1;
  final Map<String, List<CubeTrack>> playlists = {};
  final TextEditingController _librarySearch = TextEditingController();
  List<CubeTrack> tracks = [];
  bool scanning = false;
  String? scanError;
  static const tabs = ['Playlists', 'Songs', 'Albums', 'Artists'];
  final library = CubeLibraryBridge();
  final player = CubePlaybackBridge();
  static const _playlistStorageKey = 'cube.library.playlists.v1';

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
    // Scan when the library is first opened so users do not need to repeat
    // a manual search just to populate their local music collection.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && tracks.isEmpty && !scanning) scanMusic();
    });
  }

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistStorageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final restored = <String, List<CubeTrack>>{};
      for (final entry in decoded.entries) {
        if (entry.key is! String || entry.value is! List) continue;
        restored[entry.key as String] = (entry.value as List)
            .whereType<Map>()
            .map((row) => CubeTrack(
              uri: row['uri'] as String? ?? '',
              title: row['title'] as String? ?? 'Unknown track',
              artist: row['artist'] as String? ?? 'Unknown artist',
              album: row['album'] as String? ?? 'Unknown album',
              duration: Duration(milliseconds: (row['durationMs'] as num?)?.toInt() ?? 0),
            ))
            .where((track) => track.uri.isNotEmpty)
            .toList();
      }
      if (mounted) setState(() { playlists..clear()..addAll(restored); });
    } catch (_) {
      // Ignore damaged preferences; the rest of the library remains available.
    }
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{
      for (final entry in playlists.entries)
        entry.key: entry.value.map((track) => {
          'uri': track.uri,
          'title': track.title,
          'artist': track.artist,
          'album': track.album,
          'durationMs': track.duration.inMilliseconds,
        }).toList(),
    };
    try {
      await prefs.setString(_playlistStorageKey, jsonEncode(data));
    } catch (_) {
      // Keep the current session usable if local preference storage is unavailable.
    }
  }

  Future<void> scanMusic() async {
    if (scanning) return;
    setState(() { scanning = true; scanError = null; });
    try {
      final found = await library.scanLocalAudio();
      if (!mounted) return;
      setState(() { tracks = found; scanning = false; });
      if (found.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No music found. Add audio files to your phone and scan again.')));
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() { scanning = false; scanError = e.message ?? 'Music access was not granted.'; });
    } catch (e) {
      if (!mounted) return;
      setState(() { scanning = false; scanError = 'Could not scan music: $e'; });
    }
  }

  Future<void> playTrack(int index) async {
    try {
      await player.setQueue(tracks, startIndex: index);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => const NowPlayingScreen()));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start playback: $e')));
    }
  }

  Future<void> createPlaylist() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Create New Playlist'),
        content: TextField(key: const Key('playlist-name-input'), controller: controller, autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()),
            child: const Text('Create')),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.isNotEmpty && mounted) {
      if (playlists.containsKey(value)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A playlist with that name already exists.')));
        return;
      }
      setState(() => playlists[value] = []);
      await _savePlaylists();
    }
  }

  Future<void> managePlaylist(String name, String action) async {
    final entries = playlists.entries.toList();
    final index = entries.indexWhere((entry) => entry.key == name);
    if (index < 0) return;

    if (action == 'rename') {
      final controller = TextEditingController(text: name);
      final renamed = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Rename Playlist'),
          content: TextField(controller: controller, autofocus: true,
            decoration: const InputDecoration(hintText: 'Playlist name')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Save')),
          ],
        ),
      );
      controller.dispose();
      if (renamed == null || renamed.isEmpty || !mounted || renamed == name) return;
      if (playlists.containsKey(renamed)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('A playlist with that name already exists.')));
        return;
      }
      setState(() {
        final updated = <String, List<CubeTrack>>{};
        for (final entry in entries) {
          updated[entry.key == name ? renamed : entry.key] = entry.value;
        }
        playlists..clear()..addAll(updated);
      });
      await _savePlaylists();
      return;
    }

    if (action == 'delete') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete Playlist?'),
          content: Text('Delete "$name" and its saved playlist entries?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete')),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
      setState(() => playlists.remove(name));
      await _savePlaylists();
      return;
    }

    final target = action == 'up' ? index - 1 : index + 1;
    if (target < 0 || target >= entries.length) return;
    final item = entries.removeAt(index);
    entries.insert(target, item);
    setState(() {
      playlists..clear();
      for (final entry in entries) {
        playlists[entry.key] = entry.value;
      }
    });
    await _savePlaylists();
  }

  Future<void> addTrackToPlaylist(CubeTrack track) async {
    if (playlists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a playlist first.')));
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Add to playlist'),
        children: playlists.keys.map((key) => SimpleDialogOption(
          onPressed: () => Navigator.pop(c, key),
          child: Text(key),
        )).toList(),
      ),
    );
    if (name == null || !mounted) return;
    final items = playlists[name]!;
    if (items.any((item) => item.uri == track.uri)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This song is already in the playlist.')));
      return;
    }
    setState(() => items.add(track));
    await _savePlaylists();
  }

  void openPlaylist(String name) {
    Navigator.push(context, MaterialPageRoute<void>(
      builder: (_) => CubePlaylistDetailScreen(
        playlistName: name,
        onPlayQueue: (queue) async {
          await player.setQueue(queue);
          if (!mounted) return;
          Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => const NowPlayingScreen()));
        },
      )));
  }

  Widget trackTile(CubeTrack track, int index) => Material(
    color: Colors.white.withOpacity(.13),
    borderRadius: BorderRadius.circular(17),
    child: ListTile(
      onTap: () => playTrack(index),
      leading: Container(width: 43, height: 43,
        decoration: BoxDecoration(color: violet.withOpacity(.35),
          borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.music_note_rounded, color: ink)),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 13)),
      subtitle: Text('${track.artist} · ${track.album}',
        maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: muted, fontSize: 10)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Add to playlist', onPressed: () => addTrackToPlaylist(track), icon: const Icon(Icons.playlist_add_rounded, color: ink, size: 20)),
        Text(NowPlayingScreen._format(track.duration),
        style: const TextStyle(color: muted, fontSize: 10)),
      ]),
    ));

  @override
  void dispose() {
    _librarySearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _librarySearch.text.trim().toLowerCase();
    final visibleTracks = tracks.asMap().entries.where((entry) {
      final track = entry.value;
      return query.isEmpty || track.title.toLowerCase().contains(query) ||
          track.artist.toLowerCase().contains(query) ||
          track.album.toLowerCase().contains(query);
    }).toList();
    final albums = tracks.map((t) => t.album).toSet().toList()..sort();
    final artists = tracks.map((t) => t.artist).toSet().toList()..sort();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      children: [
        Row(children: [
          const Expanded(child: Text('My Library', style: TextStyle(
            color: ink, fontSize: 28, fontWeight: FontWeight.w800))),
          _CircleButton(Icons.search_rounded, () => setState(() => selected = 1)),
          const SizedBox(width: 9),
          _CircleButton(Icons.add_rounded, createPlaylist),
        ]),
        const SizedBox(height: 16),
        Material(color: Colors.white.withOpacity(.18),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(onTap: scanning ? null : scanMusic,
            borderRadius: BorderRadius.circular(18),
            child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
              Icon(scanning ? Icons.sync_rounded : Icons.folder_open_rounded, color: ink, size: 25),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(scanning ? 'Scanning phone storage…' : 'Scan phone for music',
                  style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 3),
                Text('${tracks.length} local tracks found · Tap to refresh',
                  style: const TextStyle(color: muted, fontSize: 10)),
              ])),
              if (scanning) const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: ink))
              else const Icon(Icons.refresh_rounded, color: ink),
            ])))),
        if (scanError != null) Padding(padding: const EdgeInsets.only(top: 8),
          child: Text(scanError!, style: const TextStyle(color: Color(0xFFFFD1D1), fontSize: 11))),
        const SizedBox(height: 14),
        TextField(
          controller: _librarySearch,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: ink, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search songs, artists or albums',
            hintStyle: const TextStyle(color: muted, fontSize: 12),
            prefixIcon: const Icon(Icons.search_rounded, color: muted),
            suffixIcon: query.isEmpty ? null : IconButton(
              onPressed: () { _librarySearch.clear(); setState(() {}); },
              icon: const Icon(Icons.close_rounded, color: muted)),
            filled: true,
            fillColor: Colors.white.withOpacity(.12),
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.14),
            borderRadius: BorderRadius.circular(24)),
          child: Row(children: List.generate(tabs.length, (i) {
            final active = selected == i;
            return Expanded(child: GestureDetector(onTap: () => setState(() => selected = i),
              child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: active ? violet.withOpacity(.9) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20)),
                child: Center(child: Text(tabs[i], style: TextStyle(color: ink,
                  fontSize: 10, fontWeight: active ? FontWeight.w800 : FontWeight.w500))))));
          }))),
        const SizedBox(height: 16),
        if (selected == 0) ...[
          Material(color: Colors.white.withOpacity(.19), borderRadius: BorderRadius.circular(19),
            child: InkWell(onTap: createPlaylist, borderRadius: BorderRadius.circular(19),
              child: const Padding(padding: EdgeInsets.all(15), child: Row(children: [
                Icon(Icons.add_rounded, color: ink, size: 30), SizedBox(width: 14),
                Expanded(child: Text('Create New Playlist', style: TextStyle(
                  color: ink, fontSize: 13, fontWeight: FontWeight.w800))),
                Icon(Icons.chevron_right_rounded, color: ink),
              ])))),
          const SizedBox(height: 12),
          if (playlists.isEmpty) const _EmptyLibrary(title: 'Your collections start here',
            subtitle: 'Create a playlist to keep your favorite music together.',
            icon: Icons.queue_music_rounded)
          else ...playlists.entries.map((entry) => _PlaylistRow(title: entry.key,
            subtitle: 'Playlist · ${entry.value.length} songs', image: 'assets/cube_mood_art.webp',
            onTap: () => openPlaylist(entry.key),
            onManage: (action) => managePlaylist(entry.key, action))),
        ] else if (selected == 1) ...[
          if (tracks.isEmpty) _EmptyLibrary(title: 'No songs scanned yet',
            subtitle: 'Tap “Scan phone for music” to find audio files stored on your device.',
            icon: Icons.music_note_rounded)
          else if (visibleTracks.isEmpty) const _EmptyLibrary(title: 'No matching songs',
            subtitle: 'Try another song, artist or album name.', icon: Icons.search_off_rounded)
          else ...visibleTracks.map((entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: trackTile(entry.value, entry.key))),
        ] else if (selected == 2) ...[
          if (albums.isEmpty) const _EmptyLibrary(title: 'No albums found',
            subtitle: 'Scan your phone to discover albums.', icon: Icons.album_rounded)
          else ...albums.map((album) => ListTile(
            leading: const Icon(Icons.album_rounded, color: ink),
            title: Text(album, style: const TextStyle(color: ink, fontSize: 13)),
            subtitle: Text('${tracks.where((t) => t.album == album).length} tracks',
              style: const TextStyle(color: muted, fontSize: 10)),
            onTap: () { final group = tracks.where((t) => t.album == album).toList();
              player.setQueue(group); Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const NowPlayingScreen())); })),
        ] else ...[
          if (artists.isEmpty) const _EmptyLibrary(title: 'No artists found',
            subtitle: 'Scan your phone to discover artists.', icon: Icons.person_rounded)
          else ...artists.map((artist) => ListTile(
            leading: const Icon(Icons.person_rounded, color: ink),
            title: Text(artist, style: const TextStyle(color: ink, fontSize: 13)),
            subtitle: Text('${tracks.where((t) => t.artist == artist).length} tracks',
              style: const TextStyle(color: muted, fontSize: 10)),
            onTap: () { final group = tracks.where((t) => t.artist == artist).toList();
              player.setQueue(group); Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const NowPlayingScreen())); })),
        ],
      ]);
  }
}

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = CubePlaybackBridge();
    return Scaffold(
      backgroundColor: const Color(0xFF8E9BE0),
      body: Stack(children: [
        const Positioned.fill(child: _Backdrop()),
        SafeArea(
          child: StreamBuilder<CubePlaybackState>(
            stream: player.playbackState,
            builder: (context, snap) {
              final state = snap.data;
              final hasTrack = state != null && state.title.isNotEmpty;
              final duration = state?.duration ?? Duration.zero;
              final position = state?.position ?? Duration.zero;
              final progress = duration.inMilliseconds > 0
                  ? (position.inMilliseconds / duration.inMilliseconds)
                      .clamp(0.0, 1.0).toDouble()
                  : 0.0;
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Row(children: [
                    IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: ink, size: 30)),
                    const Expanded(
                      child: Column(children: [
                        Text('Now Playing',
                            style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 14)),
                        SizedBox(height: 3),
                        Text('Playlist · MMS',
                            style: TextStyle(color: muted, fontSize: 10)),
                      ]),
                    ),
                    IconButton(
                        onPressed: () => ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                                content: Text('Player options'))),
                        icon: const Icon(Icons.more_vert_rounded, color: ink)),
                  ]),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(26, 8, 26, 20),
                    child: Column(children: [
                      AspectRatio(
                        aspectRatio: .98,
                        child: Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFF474EAA)
                                        .withOpacity(.3),
                                    blurRadius: 28,
                                    offset: const Offset(0, 14))
                              ]),
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: ColoredBox(
                                color: const Color(0xFF10152D),
                                child: Image.asset(
                                  'assets/cube_player_art.webp',
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  filterQuality: FilterQuality.high,
                                ),
                              )),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(hasTrack ? state!.title : 'Nothing playing',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: ink,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 5),
                                Text(
                                    hasTrack
                                        ? 'MMS · Local audio'
                                        : 'Choose a song from your library',
                                    style: const TextStyle(
                                        color: muted, fontSize: 13)),
                              ]),
                        ),
                        IconButton(
                            onPressed: hasTrack
                                ? () => ScaffoldMessenger.of(context)
                                    .showSnackBar(const SnackBar(
                                        content: Text('Added to favorites')))
                                : null,
                            icon: const Icon(Icons.favorite_rounded),
                            color: Colors.white),
                      ]),
                      const SizedBox(height: 20),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            activeTrackColor: Colors.white,
                            inactiveTrackColor: Colors.white38,
                            thumbColor: pink),
                        child: Slider(
                          value: progress,
                          onChanged: hasTrack && duration > Duration.zero
                              ? (v) => player.seekTo(Duration(
                                  milliseconds:
                                      (duration.inMilliseconds * v).round()))
                              : null,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_format(position),
                                  style: const TextStyle(
                                      color: muted, fontSize: 10)),
                              Text(_format(duration),
                                  style: const TextStyle(
                                      color: muted, fontSize: 10)),
                            ]),
                      ),
                      const SizedBox(height: 18),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _Control(Icons.shuffle_rounded,
                                onTap: hasTrack ? () {} : null),
                            _Control(Icons.skip_previous_rounded,
                                size: 34,
                                onTap: hasTrack ? player.previous : null),
                            _PlayButton(
                                size: 68,
                                icon: hasTrack && state!.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                onTap: hasTrack
                                    ? () => state.isPlaying
                                        ? player.pause()
                                        : player.resume()
                                    : null),
                            _Control(Icons.skip_next_rounded,
                                size: 34,
                                onTap: hasTrack ? player.next : null),
                            _Control(Icons.repeat_rounded,
                                onTap: hasTrack ? () {} : null),
                          ]),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.18),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                                color: Colors.white.withOpacity(.27))),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              const Icon(Icons.devices_rounded, color: ink),
                              IconButton(
                                  tooltip: 'Open immersive visualizer',
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const MmsFullscreenPlayerScreen())),
                                  icon: const Icon(Icons.fullscreen_rounded),
                                  color: ink),
                              IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CubeEqualizerScreen())), icon: const Icon(Icons.tune_rounded), color: ink),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }

  static String _format(Duration d) =>
      '${d.inMinutes}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
}

class _Featured extends StatelessWidget {
  const _Featured({required this.onPlay});
  final VoidCallback onPlay;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: SizedBox(
          height: 225,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset(
              'assets/cube_mood_art.webp',
              fit: BoxFit.contain,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
            const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0xB8322C66), Color(0x10242A66)]))),
            const Positioned(
                left: 20,
                top: 20,
                child: Text('TODAY’S PICK',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700))),
            const Positioned(
                left: 20,
                top: 48,
                child: Text('Dreamy\nEscape',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        height: 1.04,
                        fontWeight: FontWeight.w800))),
            const Positioned(
                left: 20,
                bottom: 58,
                child: Text('Chill Vibes · Your quiet moment',
                    style: TextStyle(color: Colors.white, fontSize: 11))),
            Positioned(
                left: 20,
                bottom: 16,
                child: _PlayButton(size: 46, onTap: onPlay)),
            Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  _Dot(active: true),
                  const SizedBox(width: 5),
                  const _Dot(),
                  const SizedBox(width: 5),
                  const _Dot(),
                ])),
          ]),
        ),
      );
}

class _MainGateways extends StatelessWidget {
  const _MainGateways({
    required this.onOnline,
    required this.onOffline,
    required this.onMovie,
  });

  final VoidCallback onOnline;
  final VoidCallback onOffline;
  final VoidCallback onMovie;

  @override
  Widget build(BuildContext context) => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    childAspectRatio: 1.30,
    children: [
      _MainGatewayTile(
        icon: Icons.language_rounded,
        title: 'Online Song',
        subtitle: 'Discover free artist music',
        accent: const Color(0xFF8FD5FF),
        onTap: onOnline,
      ),
      _MainGatewayTile(
        icon: Icons.library_music_rounded,
        title: 'Offline Song',
        subtitle: 'Play music on this phone',
        accent: const Color(0xFFFFD58A),
        onTap: onOffline,
      ),
      const _MainGatewayTile(
        icon: Icons.auto_stories_rounded,
        title: 'eBook',
        subtitle: 'Not included in this build',
        accent: Color(0xFFCBB9FF),
        enabled: false,
      ),
      _MainGatewayTile(
        icon: Icons.movie_creation_outlined,
        title: 'Movie',
        subtitle: 'Open movie destination',
        accent: const Color(0xFFFFA9CF),
        onTap: onMovie,
      ),
    ],
  );
}

class _MainGatewayTile extends StatelessWidget {
  const _MainGatewayTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final body = ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(enabled ? .17 : .09),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: Colors.white.withOpacity(enabled ? .34 : .16),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(enabled ? .15 : .06),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(enabled ? .22 : .10),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: accent.withOpacity(.45)),
                  ),
                  child: Icon(icon, color: enabled ? accent : accent.withOpacity(.55), size: 21),
                ),
                const Spacer(),
                if (enabled)
                  Icon(Icons.arrow_outward_rounded, color: Colors.white.withOpacity(.72), size: 17)
                else
                  const Text('SOON', style: TextStyle(
                    color: Color(0xFFC8C5D8), fontSize: 8,
                    letterSpacing: 1.1, fontWeight: FontWeight.w800)),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(
                  color: enabled ? ink : ink.withOpacity(.55),
                  fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? muted : muted.withOpacity(.48),
                    fontSize: 9.5)),
              ]),
            ],
          ),
        ),
      ),
    );
    if (!enabled || onTap == null) {
      return Semantics(
        button: false,
        enabled: false,
        label: '$title. $subtitle',
        child: body,
      );
    }
    return Semantics(
      button: true,
      enabled: true,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: onTap,
          child: body,
        ),
      ),
    );
  }
}

class _MoodGrid extends StatelessWidget {
  const _MoodGrid();
  static const items = <(String, IconData, Color)>[
    ('Pop', Icons.music_note_rounded, pink),
    ('Chill', Icons.cloud_rounded, Color(0xFF8CE8F8)),
    ('Workout', Icons.fitness_center_rounded, Color(0xFFFFC3D9)),
    ('Party', Icons.celebration_rounded, Color(0xFFCBB9FF)),
    ('Focus', Icons.self_improvement_rounded, Color(0xFFFFE0A0)),
    ('Sleep', Icons.nightlight_round, Color(0xFFA6B9FF)),
  ];
  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 1.12,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10),
        itemBuilder: (_, i) => Container(
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(.17),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(.27))),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(items[i].$2, color: items[i].$3, size: 27),
            const SizedBox(height: 7),
            Text(items[i].$1,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _Search extends StatelessWidget {
  const _Search({required this.controller, required this.onSubmit});
  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                height: 49,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                    color: glass,
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: Colors.white.withOpacity(.32))),
                child: Row(children: [
                  const Icon(Icons.search_rounded, color: ink, size: 21),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onSubmitted: onSubmit,
                      cursorColor: ink,
                      style: const TextStyle(color: ink, fontSize: 13),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Search songs, artists...',
                        hintStyle: TextStyle(color: muted, fontSize: 13),
                        isCollapsed: true,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _CircleButton(Icons.tune_rounded, () {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Music filters will apply when your library is connected.')));
        }, size: 49),
      ]);
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.action = ''});
  final String title;
  final String action;
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(title,
            style: const TextStyle(
                color: ink, fontSize: 17, fontWeight: FontWeight.w800)),
        const Spacer(),
        if (action.isNotEmpty)
          Text(action,
              style: const TextStyle(
                  color: muted, fontSize: 11, fontWeight: FontWeight.w600)),
      ]);
}

class _RecentTile extends StatelessWidget {
  const _RecentTile(
      {required this.image,
      required this.title,
      required this.subtitle,
      required this.onTap});
  final String image, title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(.17),
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: Colors.white.withOpacity(.23))),
            child: Row(children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: ColoredBox(
                    color: const Color(0x2210152D),
                    child: Image.asset(
                      image,
                      width: 47,
                      height: 47,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.high,
                    ),
                  )),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 10)),
                  ])),
              const Icon(Icons.chevron_right_rounded, color: ink, size: 27),
            ]),
          ),
        ),
      );
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Colors.white.withOpacity(.2),
            child: InkWell(
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                child: Row(children: [
                  Icon(Icons.album_rounded, color: ink, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text('Open Now Playing',
                          style: TextStyle(
                              color: ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700))),
                  Icon(Icons.keyboard_arrow_up_rounded, color: ink),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _ExploreLink extends StatelessWidget {
  const _ExploreLink(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white.withOpacity(.16),
          borderRadius: BorderRadius.circular(18),
          child: ListTile(
            onTap: onTap,
            leading: Icon(icon, color: ink),
            title: Text(title,
                style: const TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w700)),
            subtitle: Text(subtitle,
                style: const TextStyle(color: muted, fontSize: 10)),
            trailing: const Icon(Icons.chevron_right_rounded, color: ink),
          ),
        ),
      );
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow(
      {required this.title,
      required this.subtitle,
      required this.image,
      required this.onTap,
      required this.onManage});
  final String title, subtitle, image;
  final VoidCallback onTap;
  final ValueChanged<String> onManage;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white.withOpacity(.18),
          borderRadius: BorderRadius.circular(19),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(19),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(image,
                        width: 57, height: 57, fit: BoxFit.cover)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: const TextStyle(color: muted, fontSize: 10)),
                    ])),
                PopupMenuButton<String>(
                  tooltip: 'Playlist options',
                  icon: const Icon(Icons.more_horiz_rounded, color: ink),
                  onSelected: onManage,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'up', child: Text('Move up')),
                    PopupMenuItem(value: 'down', child: Text('Move down')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
            ),
          ),
        ),
      );
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary(
      {required this.title, required this.subtitle, required this.icon});
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(.13),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(.25))),
        child: Column(children: [
          Icon(icon, color: Colors.white.withOpacity(.9), size: 39),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 11, height: 1.4)),
        ]),
      );
}

class _Dock extends StatelessWidget {
  const _Dock({required this.selected, required this.onTap});
  final int selected;
  final ValueChanged<int> onTap;
  static const items = <(IconData, String)>[
    (Icons.home_rounded, 'Home'),
    (Icons.search_rounded, 'Explore'),
    (Icons.library_music_rounded, 'Library'),
  ];
  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                decoration: BoxDecoration(
                    color: const Color(0xB9FFFFFF),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Colors.white.withOpacity(.56)),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF4655A8).withOpacity(.2),
                          blurRadius: 22,
                          offset: const Offset(0, 9))
                    ]),
                child: Row(
                    children: List.generate(items.length, (i) {
                  final active = selected == i;
                  return Expanded(
                    child: InkWell(
                      onTap: () => onTap(i),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 38,
                            height: 32,
                            decoration: BoxDecoration(
                                color: active
                                    ? violet.withOpacity(.76)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(15)),
                            child: Icon(items[i].$1, color: ink, size: 20),
                          ),
                          const SizedBox(height: 3),
                          Text(items[i].$2,
                              style: TextStyle(
                                  color: active
                                      ? violet
                                      : const Color(0xFF59699F),
                                  fontSize: 9,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600)),
                        ]),
                      ),
                    ),
                  );
                })),
              ),
            ),
          ),
        ),
      );
}

class _CircleButton extends StatelessWidget {
  const _CircleButton(this.icon, this.onTap,
      {this.dot = false, this.size = 40});
  final IconData icon;
  final VoidCallback onTap;
  final bool dot;
  final double size;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(.2),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(alignment: Alignment.center, children: [
              Icon(icon, color: ink, size: 21),
              if (dot)
                Positioned(
                  right: 9,
                  top: 8,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration:
                        const BoxDecoration(color: pink, shape: BoxShape.circle),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _SheetRow extends StatelessWidget {
  const _SheetRow(this.icon, this.title, this.onTap);
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: ink),
        title: Text(title,
            style: const TextStyle(
                color: ink, fontWeight: FontWeight.w700, fontSize: 14)),
        trailing: const Icon(Icons.chevron_right_rounded, color: muted),
      );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton(
      {required this.onTap,
      this.size = 48,
      this.icon = Icons.play_arrow_rounded});
  final VoidCallback? onTap;
  final double size;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(.88),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: violet, size: size * .58)),
        ),
      );
}

class _Control extends StatelessWidget {
  const _Control(this.icon, {required this.onTap, this.size = 25});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  @override
  Widget build(BuildContext context) => IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: size),
      color: ink,
      disabledColor: ink.withOpacity(.45));
}

class _Dot extends StatelessWidget {
  const _Dot({this.active = false});
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
        width: active ? 15 : 5,
        height: 5,
        decoration: BoxDecoration(
            color: active ? pink : Colors.white.withOpacity(.58),
            borderRadius: BorderRadius.circular(5)),
      );
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({super.key});
  @override
  Widget build(BuildContext context) => VideoLiveBackground(
        gifCatalog: scenicGifCatalogFromManifest(scenicGifManifest),
        weatherLoader: _loadSelectedScenicWeather,
      );
}

Future<ScenicWeatherSnapshot?> _loadSelectedScenicWeather() async {
  final locationStore = ScenicCityLocationStore();
  final ScenicCityLocation? location;
  try {
    final saved = await locationStore.read();
    // A manually selected city is respected. Otherwise request a one-shot
    // device location through Android's normal permission prompt.
    if (saved != null && saved.name != 'Current location') {
      location = saved;
    } else {
      location = await locationStore.currentDeviceLocationAndSave() ?? saved;
    }
  } finally {
    locationStore.dispose();
  }
  if (location == null) return null;
  final preferences = await SharedPreferences.getInstance();
  final provider = ScenicWeatherProvider(preferences: preferences);
  try {
    final entry = await provider.refresh(
      latitude: location.latitude,
      longitude: location.longitude,
    );
    return entry?.snapshot;
  } finally {
    provider.dispose();
  }
}
