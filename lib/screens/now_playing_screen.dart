import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../audio/mms_playback_bridge.dart';
import 'equalizer_screen.dart';
import 'visualizer_prototype_screen.dart';
import '../widgets/mms_reactive_visualizer.dart';

const _npInk = Color(0xFFF9F8FF);
const _npMuted = Color(0xFFDCE0FF);
const _npPink = Color(0xFFF28CCF);

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});
  static String formatDuration(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = value.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final MmsPlaybackBridge _player = MmsPlaybackBridge();
  final MmsLibraryBridge _library = MmsLibraryBridge();
  final Map<String, Future<Uint8List?>> _localArtworkCache = {};
  late final Stream<MmsPlaybackState> _playbackState = _player.playbackState;
  Timer? _sleepCountdown;
  Duration? _sleepRemaining;
  int _crossfadeSeconds = 5;

  @override
  void initState() {
    super.initState();
    _player.getSleepTimerRemaining().then((remaining) {
      if (mounted && remaining != null) _watchSleepTimer(remaining);
    }).catchError((_) {});
    _player.getCrossfadeDuration().then((duration) {
      if (mounted) setState(() => _crossfadeSeconds = (duration.inMilliseconds / 1000).round());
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

  Widget _fallbackArtwork() => const Center(child: Icon(
    Icons.graphic_eq_rounded, color: Color(0xFF9FEAFF), size: 112,
  ));

  Future<Uint8List?> _loadLocalArtwork(String uri) {
    final existing = _localArtworkCache.remove(uri);
    if (existing != null) {
      _localArtworkCache[uri] = existing;
      return existing;
    }
    final future = _library.loadArtwork(uri);
    _localArtworkCache[uri] = future;
    while (_localArtworkCache.length > 12) {
      _localArtworkCache.remove(_localArtworkCache.keys.first);
    }
    return future;
  }

  Widget _artwork(String? raw) {
    final uri = Uri.tryParse(raw ?? '');
    if (uri == null) return _fallbackArtwork();
    if (uri.scheme == 'content' && uri.authority == 'media') {
      final future = _loadLocalArtwork(raw!);
      return FutureBuilder<Uint8List?>(
        future: future,
        builder: (context, snapshot) => snapshot.hasData
            ? Image.memory(snapshot.data!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackArtwork())
            : _fallbackArtwork(),
      );
    }
    if (uri.scheme != 'https' || uri.userInfo.isNotEmpty) return _fallbackArtwork();
    return Image.network(raw!, fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _fallbackArtwork(),
      loadingBuilder: (context, child, progress) => progress == null
          ? child : _fallbackArtwork(),
    );
  }

  Future<void> _showPlayerOptions() async {
    var seconds = _crossfadeSeconds;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Playback transitions'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(seconds == 0 ? 'Off' : '$seconds-second crossfade',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Slider(
              value: seconds.toDouble(), min: 0, max: 12, divisions: 12,
              onChanged: (value) => setDialogState(() => seconds = value.round()),
            ),
            const Text('MMS starts the next track underneath the current one, then smoothly blends between them. Set to Off for normal track changes.',
              style: TextStyle(fontSize: 11, height: 1.45)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, seconds), child: const Text('Apply')),
          ],
        ),
      ),
    );
    if (selected == null) return;
    try {
      await _player.setCrossfadeDuration(Duration(seconds: selected));
      if (mounted) setState(() => _crossfadeSeconds = selected);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not change crossfade: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return Scaffold(
      backgroundColor: const Color(0xFF050713),
      body: Stack(children: [
        const Positioned.fill(child: MmsReactiveVisualizer()),
        const Positioned.fill(child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x33030818), Color(0x11030818), Color(0xCC030611)],
              stops: [0, .48, 1],
            ),
          ),
        )),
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
                            color: _npInk, size: 30)),
                    Expanded(
                      child: Column(children: [
                        Text('Now Playing',
                            style: TextStyle(
                                color: _npInk,
                                fontWeight: FontWeight.w800,
                                fontSize: 14)),
                        SizedBox(height: 3),
                        Text(
                            state != null && state.queueSize > 0
                                ? 'TRACK ${state.currentIndex + 1} OF ${state.queueSize}'
                                : 'MMS PLAYER',
                            style: const TextStyle(color: _npMuted, fontSize: 10)),
                      ]),
                    ),
                    IconButton(
                        tooltip: 'Playback transitions',
                        onPressed: _showPlayerOptions,
                        icon: const Icon(Icons.more_vert_rounded, color: _npInk)),
                  ]),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(26, 8, 26, 20),
                    child: Column(children: [
                      const SizedBox(height: 34),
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
                                        color: _npInk,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 5),
                                Text(
                                    hasTrack
                                        ? (state!.artist.isNotEmpty ? state.artist : 'MMS audio')
                                        : 'Choose a song from your library',
                                    style: const TextStyle(
                                        color: _npMuted, fontSize: 13)),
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
                            thumbColor: _npPink),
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
                              Text(NowPlayingScreen.formatDuration(position),
                                  style: const TextStyle(
                                      color: _npMuted, fontSize: 10)),
                              Text(NowPlayingScreen.formatDuration(duration),
                                  style: const TextStyle(
                                      color: _npMuted, fontSize: 10)),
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
                          const Icon(Icons.bedtime_rounded, color: _npInk, size: 19),
                          const SizedBox(width: 9),
                          Expanded(child: Text(
                            _sleepRemaining == null
                              ? 'Listening timer'
                              : 'Pauses in ${_sleepRemaining!.inHours.toString().padLeft(2, '0')}:${(_sleepRemaining!.inMinutes % 60).toString().padLeft(2, '0')}:${(_sleepRemaining!.inSeconds % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(color: _npInk, fontSize: 11, fontWeight: FontWeight.w700),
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
                        style: TextButton.styleFrom(foregroundColor: _npInk),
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
                              const Icon(Icons.devices_rounded, color: _npInk),
                              IconButton(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const VisualizerPrototypeScreen())),
                                  icon: const Icon(Icons.graphic_eq_rounded),
                                  color: _npInk),
                              IconButton(
                                tooltip: 'Open equalizer',
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: const Color(0xFF10152E),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                                  ),
                                  builder: (sheetContext) => SizedBox(
                                    height: MediaQuery.of(sheetContext).size.height * .88,
                                    child: const ClipRRect(
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                                      child: MmsEqualizerScreen(),
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.tune_rounded),
                                color: _npInk,
                              ),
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

  static String formatDuration(Duration d) =>
      '${d.inMinutes}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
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
              child: Icon(icon, color: _npPink, size: size * .58)),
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
      color: active ? _npPink : _npInk,
      disabledColor: _npInk.withOpacity(.45));
}

