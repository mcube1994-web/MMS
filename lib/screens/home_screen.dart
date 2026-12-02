import 'dart:ui';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'equalizer_screen.dart';
import 'sound_environment_screen.dart';
import 'anime_browser_screen.dart';
import 'online_music_screen.dart';
import 'movie_browser_screen.dart';
import '../audio/mms_playback_bridge.dart';
import '../audio/mms_equalizer_bridge.dart';
import '../audio/mms_downloads_bridge.dart';
import '../background/scenic_city_location.dart';
import '../background/mms_global_wallpaper.dart';
import 'visualizer_prototype_screen.dart';
import 'mind_space_screen.dart';
import 'quick_bubble_settings_screen.dart';
import 'voice_assistant_screen.dart';
import 'permission_setup_screen.dart';
import 'playlist_detail_screen.dart';

const ink = Color(0xFFF9F8FF);
const muted = Color(0xFFDCE0FF);
const violet = Color(0xFF8B6CFA);
const pink = Color(0xFFF28CCF);
const glass = Color(0x36FFFFFF);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int tab;
  @override
  void initState() {
    super.initState();
    tab = widget.initialTab.clamp(0, 2).toInt();
  }
  int libraryInitialTab = 1;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void openPlayer() {
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()));
  }

  void openVisualizer() {
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const VisualizerPrototypeScreen()));
  }

  void _openQuickDestination(String destination) {
    switch (destination) {
      case 'voice':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MmsVoiceAssistantScreen()));
        break;
      case 'music':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MmsOnlineMusicScreen()));
        break;
      case 'movies':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MovieBrowserScreen()));
        break;
      case 'anime':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const AnimeBrowserScreen()));
        break;
      case 'visualizer':
        openVisualizer();
        break;
      case 'equalizer':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MmsEqualizerScreen()));
        break;
      case 'sound':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MmsSoundEnvironmentScreen()));
        break;
      case 'mind':
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const MindSpaceScreen()));
        break;
      case 'library':
        setState(() { libraryInitialTab = 1; tab = 2; });
        break;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          SafeArea(
            bottom: false,
            child: IndexedStack(index: tab, children: [
              _home(),
              _explore(),
              _LibraryScreen(initialTab: libraryInitialTab),
            ]),
          ),
        ]),
        bottomNavigationBar: _Dock(
          selected: tab,
          onTap: (i) => setState(() => tab = i),
        ),
      );

  Widget _home() {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : (hour < 17 ? 'Good Afternoon' : (hour < 21 ? 'Good Evening' : 'Good Night'));
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      children: [
        Row(children: [
          _CircleButton(Icons.menu_rounded, _menu),
          const Spacer(),
          const Text('MMS', style: TextStyle(color: ink, letterSpacing: 2.4, fontSize: 11, fontWeight: FontWeight.w800)),
          const Spacer(),
          _CircleButton(Icons.notifications_none_rounded, _notifications, dot: true),
        ]),
        const SizedBox(height: 30),
        Text(greeting, style: const TextStyle(color: muted, fontSize: 15)),
        const SizedBox(height: 5),
        const Text('Your music, your universe.', style: TextStyle(
          color: ink, fontSize: 27, height: 1.12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Music, movies and immersive worlds — together in one place.',
          style: TextStyle(color: muted, fontSize: 12, height: 1.45)),
        const SizedBox(height: 22),
        _Search(controller: search, onSubmit: (_) => setState(() => tab = 1)),
        const SizedBox(height: 25),
        const Text('CHOOSE YOUR WORLD', style: TextStyle(
          color: muted, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
        const SizedBox(height: 13),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.18,
          children: [
            _MmsGatewayCard(
              icon: Icons.cloud_download_rounded,
              title: 'Online Song',
              subtitle: 'Discover and stream',
              accent: const Color(0xFF8BCBFF),
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const MmsOnlineMusicScreen())),
            ),
            _MmsGatewayCard(
              icon: Icons.library_music_rounded,
              title: 'Offline Song',
              subtitle: 'Music on your phone',
              accent: const Color(0xFFE7B6FF),
              onTap: () => setState(() { libraryInitialTab = 4; tab = 2; }),
            ),
            _MmsGatewayCard(
              icon: Icons.auto_stories_rounded,
              title: 'eBook',
              subtitle: 'eBook features excluded from this build',
              accent: const Color(0xFFFFD69A),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('eBook features are outside this delivery scope.'))),
            ),
            _MmsGatewayCard(
              icon: Icons.movie_creation_outlined,
              title: 'Movie',
              subtitle: 'Explore movies',
              accent: const Color(0xFF9FE4D2),
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const MovieBrowserScreen())),
            ),
          ],
        ),
        const SizedBox(height: 23),
        const Text('MORE TO EXPLORE', style: TextStyle(
          color: muted, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _ExploreLink(
          icon: Icons.graphic_eq_rounded,
          title: 'Immersive Visualizers',
          subtitle: 'Explore Mms visual worlds',
          onTap: openVisualizer),
        _ExploreLink(
          icon: Icons.nights_stay_rounded,
          title: 'Mind Space · Night Radio',
          subtitle: 'Gentle stories and quiet listening',
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => const MindSpaceScreen()))),
        _ExploreLink(
          icon: Icons.bubble_chart_rounded,
          title: 'Quick Bubble',
          subtitle: 'In-app floating shortcuts',
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => const QuickBubbleSettingsScreen()))),
        _MiniPlayer(onTap: openPlayer),
      ],
    );
  }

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
              icon: Icons.security_rounded,
              title: 'Permissions',
              subtitle: 'Review location, media, microphone and notification access',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => MmsPermissionSetupScreen(
                  onComplete: () => Navigator.pop(context))))),
          _ExploreLink(
              icon: Icons.mic_rounded,
              title: 'Hey Joy · Voice Assistant',
              subtitle: 'Use spoken commands to control MMS',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const MmsVoiceAssistantScreen()))),
          _ExploreLink(
              icon: Icons.cloud_download_rounded,
              title: 'Online Music',
              subtitle: 'Search available music providers without login',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const MmsOnlineMusicScreen()))),
          _ExploreLink(
              icon: Icons.graphic_eq_rounded,
              title: 'Immersive Visualizers',
              subtitle: 'Explore 30 visual worlds',
              onTap: openVisualizer),
          _ExploreLink(
              icon: Icons.library_music_rounded,
              title: 'My Library',
              subtitle: 'Your songs, albums and playlists',
              onTap: () => setState(() => tab = 2)),
          _ExploreLink(
              icon: Icons.bubble_chart_rounded,
              title: 'Quick Bubble',
              subtitle: 'Configure the in-app floating shortcuts',
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const QuickBubbleSettingsScreen()))),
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
                _SheetRow(Icons.mic_rounded, 'Hey Joy · Voice Assistant', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const MmsVoiceAssistantScreen()));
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
                    builder: (_) => const MmsEqualizerScreen()));
                }),
                _SheetRow(Icons.surround_sound_rounded, 'Sound Environment', () {
                  Navigator.pop(c);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const MmsSoundEnvironmentScreen()));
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
                    mmsWallpaperRefresh.value++;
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
                  ? 'Choose a city to let Mms match its background to local weather.'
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
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy ? null : () async {
                    setDialogState(() { busy = true; error = ''; });
                    try {
                      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
                      if (!serviceEnabled) {
                        throw StateError('Turn on Location Services and try again.');
                      }
                      var permission = await Geolocator.checkPermission();
                      if (permission == LocationPermission.denied) {
                        permission = await Geolocator.requestPermission();
                      }
                      if (permission == LocationPermission.denied ||
                          permission == LocationPermission.deniedForever) {
                        throw StateError('Location permission was not granted. You can still choose a city manually.');
                      }
                      final position = await Geolocator.getCurrentPosition(
                        locationSettings: const LocationSettings(
                          accuracy: LocationAccuracy.low,
                          timeLimit: Duration(seconds: 12),
                        ),
                      );
                      current = await store.saveCoordinates(
                        name: 'Current location',
                        latitude: position.latitude,
                        longitude: position.longitude,
                      );
                      locationChanged = true;
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    } catch (e) {
                      setDialogState(() {
                        error = e.toString().replaceFirst('Bad state: ', '');
                        busy = false;
                      });
                    }
                  },
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                  label: const Text('Use current location'),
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

class _LibraryScreen extends StatefulWidget {
  const _LibraryScreen({this.initialTab = 1});
  final int initialTab;
  @override
  State<_LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<_LibraryScreen> {
  late int selected = widget.initialTab;
  final Map<String, List<MmsTrack>> playlists = {};
  List<MmsTrack> tracks = [];
  bool scanning = false;
  String? scanError;
  static const tabs = ['Playlists', 'Songs', 'Albums', 'Artists', 'Downloads'];
  final library = MmsLibraryBridge();
  final player = MmsPlaybackBridge();
  final downloadsBridge = MmsDownloadsBridge();
  List<MmsOfflineDownload> downloads = [];
  bool loadingDownloads = false;
  static const _playlistStorageKey = 'mms.library.playlists.v1';

  @override
  void didUpdateWidget(covariant _LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      selected = widget.initialTab;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
    _loadDownloads();
  }

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistStorageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final restored = <String, List<MmsTrack>>{};
      for (final entry in decoded.entries) {
        if (entry.key is! String || entry.value is! List) continue;
        restored[entry.key as String] = (entry.value as List)
            .whereType<Map>()
            .map((row) => MmsTrack(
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

  Future<void> _loadDownloads() async {
    if (loadingDownloads) return;
    setState(() => loadingDownloads = true);
    try {
      final found = await downloadsBridge.list();
      if (!mounted) return;
      setState(() { downloads = found; loadingDownloads = false; scanError = null; });
    } catch (error) {
      if (!mounted) return;
      setState(() { loadingDownloads = false; scanError = 'Could not load downloads: $error'; });
    }
  }

  Future<void> _playDownload(MmsOfflineDownload item) async {
    if (!item.isReady) return;
    try {
      await player.setQueue([
        MmsTrack(uri: item.uri, title: item.title, artist: item.artist, album: item.provider),
      ]);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => const NowPlayingScreen()));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not play offline track: $error')));
    }
  }

  Future<void> _removeDownload(MmsOfflineDownload item) async {
    try {
      await downloadsBridge.remove(item.id);
      await _loadDownloads();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not remove download: $error')));
    }
  }

  Future<void> scanMusic() async {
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
        content: TextField(controller: controller, autofocus: true,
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
        final updated = <String, List<MmsTrack>>{};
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

  Future<void> addTrackToPlaylist(MmsTrack track) async {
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
      builder: (_) => MmsPlaylistDetailScreen(
        playlistName: name,
        onPlayQueue: (queue) async {
          await player.setQueue(queue);
          if (!mounted) return;
          Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => const NowPlayingScreen()));
        },
      )));
  }

  Widget trackTile(MmsTrack track, int index) => Material(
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
  Widget build(BuildContext context) {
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
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.14),
            borderRadius: BorderRadius.circular(24)),
          child: Row(children: List.generate(tabs.length, (i) {
            final active = selected == i;
            return Expanded(child: GestureDetector(onTap: () { setState(() => selected = i); if (i == 4) _loadDownloads(); },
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
            subtitle: 'Playlist · ${entry.value.length} songs',
            onTap: () => openPlaylist(entry.key),
            onManage: (action) => managePlaylist(entry.key, action))),
        ] else if (selected == 1) ...[
          if (tracks.isEmpty) _EmptyLibrary(title: 'No songs scanned yet',
            subtitle: 'Tap “Scan phone for music” to find audio files stored on your device.',
            icon: Icons.music_note_rounded)
          else ...List.generate(tracks.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 8), child: trackTile(tracks[i], i))),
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
        ] else if (selected == 3) ...[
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
        ] else ...[
          Row(children: [
            const Expanded(child: Text('Offline downloads', style: TextStyle(
              color: ink, fontSize: 15, fontWeight: FontWeight.w800))),
            IconButton(onPressed: loadingDownloads ? null : _loadDownloads,
              icon: const Icon(Icons.refresh_rounded, color: ink)),
          ]),
          if (loadingDownloads && downloads.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: ink)))
          else if (downloads.isEmpty)
            const _EmptyLibrary(title: 'No offline downloads yet',
              subtitle: 'Download rights-approved music from Online Music. It will be available here without a connection.',
              icon: Icons.download_for_offline_rounded)
          else ...downloads.map((item) => Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.09),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 7),
                leading: Icon(item.isReady ? Icons.offline_pin_rounded :
                  (item.status == 'failed' ? Icons.error_outline_rounded : Icons.downloading_rounded),
                  color: item.isReady ? const Color(0xFF8DE0C1) : ink),
                title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
                subtitle: Text('${item.artist} · ${item.status.toUpperCase()}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 9)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (item.isReady) IconButton(
                    tooltip: 'Play offline',
                    onPressed: () => _playDownload(item),
                    icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF49B4FF))),
                  IconButton(
                    tooltip: 'Remove download',
                    onPressed: () => _removeDownload(item),
                    icon: const Icon(Icons.delete_outline_rounded, color: muted)),
                ]),
              ),
              if (item.status == 'downloading' || item.status == 'pending')
                Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: LinearProgressIndicator(
                    value: item.progress > 0 ? item.progress : null,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF8DE0C1)))),
            ]),
          )),
        ],
      ]);
  }
}

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});
  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final MmsPlaybackBridge _player = MmsPlaybackBridge();
  late final Stream<MmsPlaybackState> _playbackState = _player.playbackState;
  Timer? _sleepCountdown;
  Duration? _sleepRemaining;

  @override
  void initState() {
    super.initState();
    _player.getSleepTimerRemaining().then((remaining) {
      if (mounted && remaining != null) _watchSleepTimer(remaining);
    }).catchError((_) {});
  }

  void _watchSleepTimer(Duration duration) {
    _sleepCountdown?.cancel();
    final deadline = DateTime.now().add(duration);
    setState(() => _sleepRemaining = duration);
    _sleepCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        timer.cancel();
        if (mounted) {
          setState(() => _sleepRemaining = null);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Sleep timer finished. Playback paused and your queue was kept.')));
        }
      } else if (mounted) {
        setState(() => _sleepRemaining = remaining);
      }
    });
  }

  Future<void> _setSleepTimer(Duration duration) async {
    try {
      final actual = await _player.setSleepTimer(duration);
      if (mounted) _watchSleepTimer(actual);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not set sleep timer: $error')));
    }
  }

  Future<void> _cancelSleepTimer() async {
    _sleepCountdown?.cancel();
    try { await _player.cancelSleepTimer(); } catch (_) {}
    if (mounted) setState(() => _sleepRemaining = null);
  }

  Future<void> _showSleepTimerDialog() async {
    var minutes = 30;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Listening timer'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$minutes minutes', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
            Slider(
              value: minutes.toDouble(), min: 15, max: 120, divisions: 21,
              onChanged: (value) => setDialogState(() => minutes = value.round()),
            ),
            const Text('MMS will pause playback and keep your current position and queue. It will not close the app or turn off your phone.',
              style: TextStyle(fontSize: 11, height: 1.45)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, minutes), child: const Text('Start timer')),
          ],
        ),
      ),
    );
    if (selected != null) await _setSleepTimer(Duration(minutes: selected));
  }

  @override
  void dispose() {
    _sleepCountdown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        SafeArea(
          child: StreamBuilder<MmsPlaybackState>(
            stream: _playbackState,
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
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF343B78), Color(0xFF171C3C), Color(0xFF442B67)],
                                ),
                              ),
                              child: const Center(child: Icon(
                                Icons.graphic_eq_rounded,
                                color: Color(0xFF9FEAFF),
                                size: 112,
                              )),
                            ),
                          ),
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
                                active: state?.shuffleEnabled == true,
                                onTap: hasTrack ? () => player.setShuffleEnabled(!state!.shuffleEnabled) : null),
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
                            _Control(state?.repeatMode == 1 ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                                active: state != null && state.repeatMode != 0,
                                onTap: hasTrack ? () => player.setRepeatMode((state!.repeatMode + 1) % 3) : null),
                          ]),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white.withOpacity(.22)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.bedtime_rounded, color: ink, size: 19),
                          const SizedBox(width: 9),
                          Expanded(child: Text(
                            _sleepRemaining == null
                              ? 'Listening timer'
                              : 'Pauses in ${_sleepRemaining!.inHours.toString().padLeft(2, '0')}:${(_sleepRemaining!.inMinutes % 60).toString().padLeft(2, '0')}:${(_sleepRemaining!.inSeconds % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700),
                          )),
                          if (_sleepRemaining != null)
                            TextButton(onPressed: _cancelSleepTimer, child: const Text('Cancel'))
                          else
                            TextButton(onPressed: _showSleepTimerDialog, child: const Text('Set')),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: hasTrack ? player.stop : null,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Stop playback'),
                        style: TextButton.styleFrom(foregroundColor: ink),
                      ),
                      const SizedBox(height: 16),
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
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const VisualizerPrototypeScreen())),
                                  icon: const Icon(Icons.graphic_eq_rounded),
                                  color: ink),
                              IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MmsEqualizerScreen())), icon: const Icon(Icons.tune_rounded), color: ink),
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
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2E477A), Color(0xFF5D4A91), Color(0xFF111B3A)],
                ),
              ),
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

class _Categories extends StatelessWidget {
  const _Categories();
  static const items = <(String, IconData, Color)>[
    ('Pop', Icons.music_note_rounded, pink),
    ('Chill', Icons.cloud_rounded, Color(0xFF8CE8F8)),
    ('Workout', Icons.fitness_center_rounded, Color(0xFFFFA6C8)),
    ('Party', Icons.celebration_rounded, Color(0xFFC3A7FF)),
    ('Focus', Icons.self_improvement_rounded, Color(0xFFFFD889)),
  ];
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: items
            .map((e) => Column(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(.2),
                        border: Border.all(
                            color: Colors.white.withOpacity(.32)),
                        boxShadow: [
                          BoxShadow(
                              color: e.$3.withOpacity(.22), blurRadius: 14)
                        ]),
                    child: Icon(e.$2, color: e.$3, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(e.$1,
                      style: const TextStyle(
                          color: ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w600)),
                ]))
            .toList(),
      );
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
                  child: Image.asset(image,
                      width: 47, height: 47, fit: BoxFit.cover)),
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

class _MiniPlayer extends StatefulWidget {
  const _MiniPlayer({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<_MiniPlayer> {
  final MmsPlaybackBridge _playback = MmsPlaybackBridge();
  late final Stream<MmsPlaybackState> _stateStream;

  @override
  void initState() {
    super.initState();
    _stateStream = _playback.playbackState;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<MmsPlaybackState>(
    stream: _stateStream,
    builder: (context, snapshot) {
      final state = snapshot.data;
      if (state == null || state.title.isEmpty || state.playbackState == 1) {
        return const SizedBox.shrink();
      }
      final isBook = state.artist.startsWith('Late Night Radio');
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Colors.white.withOpacity(.2),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    if (isBook) {
                      Navigator.push(context, MaterialPageRoute<void>(
                        builder: (_) => const MindSpaceScreen()));
                    } else {
                      widget.onTap();
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                    child: Row(children: [
                      Icon(isBook ? Icons.menu_book_rounded : Icons.album_rounded,
                        color: ink, size: 22),
                      const SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isBook ? 'NOW LISTENING · NIGHT RADIO' : 'NOW PLAYING',
                            style: const TextStyle(color: muted, fontSize: 8, letterSpacing: 1, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 3),
                          Text(state.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
                          Text(state.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: muted, fontSize: 9)),
                        ],
                      )),
                    ]),
                  ),
                ),
              ),
              IconButton(
                tooltip: state.isPlaying ? 'Pause playback' : 'Resume playback',
                onPressed: () async {
                  if (state.isPlaying) {
                    await _playback.pause();
                  } else {
                    await _playback.resume();
                  }
                },
                icon: Icon(state.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                  color: ink, size: 29),
              ),
              IconButton(
                tooltip: 'Stop playback and clear queue',
                onPressed: _playback.stop,
                icon: const Icon(Icons.stop_circle_outlined, color: ink, size: 25),
              ),
              const SizedBox(width: 7),
            ]),
          ),
        ),
      );
    },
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
      required this.onTap,
      required this.onManage});
  final String title, subtitle;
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
                Container(
                  width: 57,
                  height: 57,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF8E7BFF), Color(0xFF315A8C), Color(0xFF171C3C)],
                    ),
                  ),
                  child: const Icon(Icons.queue_music_rounded, color: Colors.white, size: 28),
                ),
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
  const _Control(this.icon, {required this.onTap, this.size = 25, this.active = false});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool active;
  @override
  Widget build(BuildContext context) => IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: size),
      color: active ? pink : ink,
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

class _MmsGatewayCard extends StatelessWidget {
  const _MmsGatewayCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(23),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 17, sigmaY: 17),
      child: Material(
        color: Colors.white.withOpacity(.10),
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white.withOpacity(.24)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent.withOpacity(.23), Colors.white.withOpacity(.045)],
              ),
              boxShadow: [BoxShadow(color: accent.withOpacity(.10), blurRadius: 22, spreadRadius: 1)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 43, height: 43,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withOpacity(.45)),
                  ),
                  child: Icon(icon, color: accent, size: 23),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 10)),
                ]),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
