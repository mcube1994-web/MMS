import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/mms_playback_bridge.dart';

const _playlistKey = 'mms.library.playlists.v1';
const _ink = Color(0xFFF9F8FF);
const _muted = Color(0xFFDCE0FF);

class MmsPlaylistDetailScreen extends StatefulWidget {
  const MmsPlaylistDetailScreen({super.key, required this.playlistName, required this.onPlayQueue});

  final String playlistName;
  final ValueChanged<List<MmsTrack>> onPlayQueue;

  @override
  State<MmsPlaylistDetailScreen> createState() =>
      _MmsPlaylistDetailScreenState();
}

class _MmsPlaylistDetailScreenState extends State<MmsPlaylistDetailScreen> {
  List<MmsTrack> _tracks = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistKey);
      if (raw == null) {
        setState(() { _tracks = const []; _loading = false; });
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded[widget.playlistName] is! List) {
        setState(() { _tracks = const []; _loading = false; });
        return;
      }
      final rows = decoded[widget.playlistName] as List;
      final restored = rows.whereType<Map>().map((row) => MmsTrack(
        uri: row['uri'] as String? ?? '',
        title: row['title'] as String? ?? 'Unknown track',
        artist: row['artist'] as String? ?? 'Unknown artist',
        album: row['album'] as String? ?? 'Unknown album',
        artworkUri: row['artworkUri'] as String?,
        duration: Duration(milliseconds: (row['durationMs'] as num?)?.toInt() ?? 0),
      )).where((track) => track.uri.isNotEmpty).toList();
      if (!mounted) return;
      setState(() { _tracks = restored; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Could not load playlist: $error'; });
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistKey);
      final decoded = raw == null ? <String, dynamic>{} : jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Saved playlist data is invalid.');
      }
      final data = <String, dynamic>{
        for (final entry in decoded.entries)
          if (entry.key is String) (entry.key as String): entry.value,
      };
      if (!data.containsKey(widget.playlistName)) {
        throw StateError('This playlist no longer exists.');
      }
      data[widget.playlistName] = _tracks.map((track) => <String, dynamic>{
        'uri': track.uri,
        'title': track.title,
        'artist': track.artist,
        'album': track.album,
        'artworkUri': track.artworkUri,
        'durationMs': track.duration.inMilliseconds,
      }).toList();
      await prefs.setString(_playlistKey, jsonEncode(data));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not save playlist changes: $error');
    }
  }

  Future<void> _remove(int index) async {
    final removed = _tracks[index];
    setState(() => _tracks = [..._tracks]..removeAt(index));
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Removed ${removed.title} from playlist.')));
  }

  Future<void> _move(int index, int offset) async {
    final target = index + offset;
    if (target < 0 || target >= _tracks.length) return;
    final updated = [..._tracks];
    final item = updated.removeAt(index);
    updated.insert(target, item);
    setState(() => _tracks = updated);
    await _save();
  }

  Future<void> _play(int index) async {
    try {
      widget.onPlayQueue(_tracks.sublist(index));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Playback could not start: $error')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF8E9BE0),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      title: Text(widget.playlistName,
        maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(child: _loading
      ? const Center(child: CircularProgressIndicator(color: _ink))
      : ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            Text('${_tracks.length} songs',
              style: const TextStyle(color: _muted, fontSize: 12)),
            if (_error != null) Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFFFD1D1))),
            ),
            if (_tracks.isEmpty) const Padding(
              padding: EdgeInsets.symmetric(vertical: 55),
              child: Column(children: [
                Icon(Icons.queue_music_rounded, color: _ink, size: 48),
                SizedBox(height: 12),
                Text('This playlist is empty',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w700)),
                SizedBox(height: 5),
                Text('Add local or playable online tracks from your library.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 11)),
              ]),
            ),
            ...List.generate(_tracks.length, (index) {
              final track = _tracks[index];
              return Container(
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ListTile(
                  onTap: () => _play(index),
                  leading: const Icon(Icons.music_note_rounded, color: _ink),
                  title: Text(track.title, maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _ink, fontSize: 12,
                      fontWeight: FontWeight.w700)),
                  subtitle: Text('${track.artist} · ${track.album}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 10)),
                  trailing: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, color: _ink),
                    onSelected: (action) {
                      if (action == 'up') _move(index, -1);
                      if (action == 'down') _move(index, 1);
                      if (action == 'remove') _remove(index);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'up', enabled: index > 0,
                        child: const Text('Move up')),
                      PopupMenuItem(value: 'down', enabled: index < _tracks.length - 1,
                        child: const Text('Move down')),
                      const PopupMenuItem(value: 'remove',
                        child: Text('Remove from playlist')),
                    ],
                  ),
                ),
              );
            }),
          ],
        )),
  );
}

