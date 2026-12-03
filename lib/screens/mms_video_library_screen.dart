import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../audio/mms_video_library_bridge.dart';

class MmsVideoLibraryScreen extends StatefulWidget {
  const MmsVideoLibraryScreen({super.key});

  @override
  State<MmsVideoLibraryScreen> createState() => _MmsVideoLibraryScreenState();
}

class _MmsVideoLibraryScreenState extends State<MmsVideoLibraryScreen> {
  final _library = MmsVideoLibraryBridge();
  late Future<List<MmsVideoTrack>> _videos;

  @override
  void initState() {
    super.initState();
    _videos = _library.scanLocalVideos();
  }

  void _refresh() {
    setState(() => _videos = _library.scanLocalVideos());
  }

  String _duration(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: const Text('LOCAL VIDEO LIBRARY'),
      actions: [IconButton(
        tooltip: 'Refresh videos',
        onPressed: _refresh,
        icon: const Icon(Icons.refresh_rounded),
      )],
    ),
    body: FutureBuilder<List<MmsVideoTrack>>(
      future: _videos,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.video_library_outlined, color: Colors.white70, size: 42),
              const SizedBox(height: 12),
              const Text('Video access is unavailable',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Allow video library access in Android Settings, then refresh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _refresh,
                icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]),
          ));
        }
        final videos = snapshot.data ?? const <MmsVideoTrack>[];
        if (videos.isEmpty) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(28),
            child: Text('No local videos were found on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70)),
          ));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          itemCount: videos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final video = videos[index];
            return Material(
              color: Colors.white.withOpacity(.065),
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                leading: Container(
                  width: 54, height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8BCBFF).withOpacity(.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_circle_fill_rounded,
                    color: Color(0xFF9FEAFF), size: 30),
                ),
                title: Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${_duration(video.duration)} · ${(video.sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                  style: const TextStyle(color: Colors.white60, fontSize: 11)),
                trailing: const Icon(Icons.play_arrow_rounded, color: Colors.white70),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                  builder: (_) => _MmsLocalVideoPlayerScreen(video: video),
                )),
              ),
            );
          },
        );
      },
    ),
  );
}

class _MmsLocalVideoPlayerScreen extends StatefulWidget {
  const _MmsLocalVideoPlayerScreen({required this.video});
  final MmsVideoTrack video;

  @override
  State<_MmsLocalVideoPlayerScreen> createState() => _MmsLocalVideoPlayerScreenState();
}

class _MmsLocalVideoPlayerScreenState extends State<_MmsLocalVideoPlayerScreen> {
  late final VideoPlayerController _controller;
  String? _error;
  double _playbackSpeed = 1.0;
  bool _immersive = false;

  Future<void> _toggleImmersive() async {
    final next = !_immersive;
    setState(() => _immersive = next);
    await SystemChrome.setEnabledSystemUIMode(
      next ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    await SystemChrome.setPreferredOrientations(next
      ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
      : const [DeviceOrientation.portraitUp]);
  }

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.contentUri(Uri.parse(widget.video.uri));
    _controller.addListener(_syncPlayerState);
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _controller.play();
    }).catchError((Object error) {
      if (mounted) setState(() => _error = error.toString());
    });
  }

  void _syncPlayerState() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_syncPlayerState);
    _controller.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: _immersive ? null : AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(widget.video.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        IconButton(tooltip: _immersive ? 'Exit fullscreen' : 'Fullscreen',
          onPressed: _toggleImmersive,
          icon: Icon(_immersive ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded)),
        PopupMenuButton<double>(
          tooltip: 'Playback speed',
          initialValue: _playbackSpeed,
          onSelected: (speed) async {
            setState(() => _playbackSpeed = speed);
            await _controller.setPlaybackSpeed(speed);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: .5, child: Text('0.5×')),
            PopupMenuItem(value: .75, child: Text('0.75×')),
            PopupMenuItem(value: 1, child: Text('Normal · 1×')),
            PopupMenuItem(value: 1.25, child: Text('1.25×')),
            PopupMenuItem(value: 1.5, child: Text('1.5×')),
            PopupMenuItem(value: 2, child: Text('2×')),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(child: Text('${_playbackSpeed}×',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
          ),
        ),
      ],
    ),
    body: Center(
      child: _error != null
        ? Padding(padding: const EdgeInsets.all(24),
            child: Text('This video could not be opened. $_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70)))
        : !_controller.value.isInitialized
          ? const CircularProgressIndicator()
          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AspectRatio(
                aspectRatio: _controller.value.aspectRatio > 0
                  ? _controller.value.aspectRatio : 16 / 9,
                child: VideoPlayer(_controller),
              ),
              const SizedBox(height: 14),
              VideoProgressIndicator(_controller, allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFF9FEAFF),
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white12,
                )),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(tooltip: _immersive ? 'Exit fullscreen' : 'Fullscreen',
                  onPressed: _toggleImmersive,
                  icon: Icon(_immersive ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                    color: Colors.white70)),
                IconButton(
                  onPressed: () {
                    final target = _controller.value.position - const Duration(seconds: 10);
                    _controller.seekTo(target < Duration.zero ? Duration.zero : target);
                  },
                  icon: const Icon(Icons.replay_10_rounded, color: Colors.white, size: 32),
                ),
                IconButton(
                  onPressed: () {
                    if (_controller.value.isPlaying) {
                      _controller.pause();
                    } else {
                      _controller.play();
                    }
                  },
                  icon: Icon(_controller.value.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                    color: Colors.white, size: 48),
                ),
                IconButton(
                  onPressed: () {
                    final target = _controller.value.position + const Duration(seconds: 10);
                    final duration = _controller.value.duration;
                    _controller.seekTo(target > duration ? duration : target);
                  },
                  icon: const Icon(Icons.forward_10_rounded, color: Colors.white, size: 32),
                ),
              ]),
            ]),
    ),
  );
}
